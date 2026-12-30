-- Port of voxel_terraces.py lines 3059-4950: ledges laid as steps
-- (ledge_lip ... faces_at_landings), solve / solve_auto / finish, the hand
-- marks (zero_of, load_marks, marked_layouts, apply_marks ...), the records
-- into relief.bin (canopy_mask ... records), merge, GROUPS, region_ties,
-- chosen_layouts, apply_file.  (cracks, overlay, main: never reached.)
--
-- Lua shapes (PLAN.md rules; cells are pyx.xy numbers):
--   * pieces, flat, kept, grids, U, kept_cuts, keep_shift, landings: pyx.odict
--     keyed xy; a piece is the array {kind, top}; a grid [j+1][i+1]; a cut
--     record (kept_cuts, cuts) the array {variant, foot, ground, wall, sides,
--     flags} as voxel_relief_fixes.parse holds them
--   * ledge_sides -> pyx.odict xy -> pyx.odict {dx, dy} -> {high, low}
--     (false for None); lay_ledges -> {sides, steps (pyx.xyset), uphill
--     (pyx.xyset)}
--   * marks (load_marks): pyx.odict xy -> {level = px|nil, piece = s|nil,
--     foot = px|nil, under = s|nil}; marked: pyx.xyset
--   * solve / solve_auto / finish -> the sol table, Python's keys (cells,
--     comp, level, U, flat, kept, pieces, dropped, keep_shift, kept_cuts,
--     kept_berm, kept_cuts_berm, landings, ledges; finish adds grids,
--     marked, under (pyx.odict xy -> "rock"|"open"))
--   * records(sol) -> pyx.odict xy -> {mask, foot, ground, wall, sides,
--     flags}: mask false | "fill" | 1-based array of 16 row bits; ground,
--     wall false for None
--   * merge(sol, relief) / apply_file: voxel_relief_fixes' parse shapes
--   * region_ties(name, prep) -> pyx.odict {a, b} -> d (gen_voxel_relief_a
--     _blocks' `counted`)
--   * canopy_mask / outline / low_side / head_mask / edge_strip: 1-based
--     arrays of 16 row ints, or nil
local V, S = ...
local py = V.require("bake/py")
local pyx = V.require("bake/gen_voxel_relief_pyx")
local json = V.require("bake/json")
local bit = require("bit")

return function(M)
  local gr = S.import("gen_voxel_relief")
  local vb = S.import("voxel_building")
  local band, bor, bnot, lshift, rshift = bit.band, bit.bor, bit.bnot, bit.lshift, bit.rshift
  local floor, abs = math.floor, math.abs
  local xy, unxy = pyx.xy, pyx.unxy

  local LEVEL, N = 16, 4
  local GROUND, TOP, ROCK, UNKNOWN = "G", "T", "R", "?"
  local H = {}            -- private helpers (keeps the installer's upvalues few)

  -- constants of other parts' ranges, as this part needs them
  H.CORNERS = { cSE = true, cSW = true, vSE = true, vSW = true }
  H.BANDS = { W = true, E = true, W2 = true, E2 = true }
  H.BANDS_CORNERS = { W = true, E = true, W2 = true, E2 = true, cSE = true, cSW = true, vSE = true, vSW = true }
  H.HEADS = { [0x068] = "W", [0x083] = "W", [0x080] = "W", [0x06a] = "E", [0x084] = "E", [0x082] = "E" }
  H.BAND_WEST = gr._set_of({ 0x070, 0x073, 0x088, 0x06b, 0x080, 0x083, 0x068, 0x172, 0x175, 0x177, 0x17a })
  H.BAND_EAST = gr._set_of({ 0x072, 0x075, 0x0a2, 0x08a, 0x06d, 0x082, 0x084, 0x06a, 0x174, 0x176, 0x17c, 0x0a4 })
  H.BOULDER_HEAD = { [0x093] = true, [0x094] = true }
  H.TWINS = { LAYOUT_ROUTE111_NO_MIRAGE_TOWER = "LAYOUT_ROUTE111" }
  H.ZERO16 = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }

  function H.truthy(v) return v ~= nil and v ~= false and v ~= 0 end
  function H.isnull(v) return v == nil or v == json.null end
  function H.nz(v) if v == nil then return false end return v end

  function H.gmin(g)
    local m = g[1][1]
    for j = 1, N + 1 do
      local r = g[j]
      for i = 1, N + 1 do if r[i] < m then m = r[i] end end
    end
    return m
  end
  function H.gmax(g)
    local m = g[1][1]
    for j = 1, N + 1 do
      local r = g[j]
      for i = 1, N + 1 do if r[i] > m then m = r[i] end end
    end
    return m
  end
  function H.gshift(g, d)
    local out = {}
    for j = 1, #g do
      local r, o = g[j], {}
      for i = 1, #r do o[i] = r[i] + d end
      out[j] = o
    end
    return out
  end
  function H.gcopy(g)
    local out = {}
    for j = 1, #g do
      local r, o = g[j], {}
      for i = 1, #r do o[i] = r[i] end
      out[j] = o
    end
    return out
  end
  -- [rec[0], rec[1] + d] + list(rec[2:])
  function H.cutshift(r, d)
    local o = { r[1], r[2] + d }
    for i = 3, #r do o[i] = r[i] end
    return o
  end
  -- Counter.most_common(1)[0]: the first key with the largest count
  function H.most_common(od)
    local best, bn
    for k, n in od:items() do
      if bn == nil or n > bn then best, bn = k, n end
    end
    return best, bn
  end
  function H.count(od, k) od:set(k, od:get(k, 0) + 1) end
  function H.four(x, y) return { xy(x - 1, y), xy(x + 1, y), xy(x, y - 1), xy(x, y + 1) } end
  function H.sorted_yx(cells)
    table.sort(cells, function(a, b)
      local ax, ay = unxy(a)
      local bx, by = unxy(b)
      if ay ~= by then return ay < by end
      return ax < bx
    end)
    return cells
  end
  function H.keys_sorted(od)
    local ks = od:keys()
    table.sort(ks)
    return ks
  end
  -- a plain membership table that also answers :has (and .pos), for sets
  -- passed to other parts only for membership
  local MEMB = { __index = {} }
  MEMB.__index.has = function(s, k) return rawget(s, k) ~= nil end
  MEMB.__index.hask = MEMB.__index.has
  function H.memb(t)
    t = setmetatable(t or {}, MEMB)
    rawset(t, "pos", t)
    return t
  end
  -- the local cells of a lid's rock and tops (c._rock_of, shared by
  -- tree_ground and behind as Python's c.__dict__ cache)
  function H.rock_of(c, lid)
    local ro = c._rock_of
    if ro == nil then ro = {}; c._rock_of = ro end
    local t = ro[lid]
    if t == nil then
      t = {}
      for r, k in c.kind:items() do
        if k == ROCK or k == TOP then
          local s = c.src:get(r)
          if s[1] == lid then t[xy(s[2], s[3])] = true end
        end
      end
      ro[lid] = t
    end
    return t
  end
  function H.union(a, b)
    local t = {}
    for k in pairs(a) do t[k] = true end
    for k in pairs(b) do t[k] = true end
    return t
  end

  -- ── ledges (py 3059-3478) ──────────────────────────────────────────────

  M._LIPS = {}

  -- 3410f93: the ledges' later rules (VOXEL_LEDGE_FIXES=0: as before 2026-12-07)  -- e3dsterr1
  M.LEDGE_FIXES = os.getenv("VOXEL_LEDGE_FIXES") ~= "0"                      -- e3dsterr1
  M.LIP_SCRAP = 0.5                                                          -- e3dsterr1
  M.LIP_LINE = 0.25                                                          -- e3dsterr1

  -- 3410f93 ledge_lip: a ledge read with no lip takes its tile's, as another  -- e3dsterr1
  -- ledge of the map shows it; a cave's scraps of lip and broken lines of a
  -- run's lip are read whole. lip: plain {[xy(px, py)] = true}.
  function H.ledge_lip_v2(lid)                                               -- e3dsterr1
    local art
    if gr.alias_of(lid) then art = S.import("voxel_cable").plain(vb.LayoutArt(lid)) else art = gr.layout_art(lid) end
    local cl = gr.ledge_lip(gr.open_roles(lid), art)
    local cells, lip0 = cl[1], cl[2]
    local lip = {}
    for k, v in pairs(lip0) do lip[k] = v end
    local function px_of(x, y)
      local px, n = {}, 0
      for j = 0, 15 do
        for i = 0, 15 do
          if lip[xy(x * 16 + i, y * 16 + j)] then px[j * 16 + i] = true; n = n + 1 end
        end
      end
      return px, n
    end
    local function fill(x, y, px)
      for p in pairs(px) do lip[xy(x * 16 + p % 16, y * 16 + floor(p / 16))] = true end
    end
    local shape, bare = {}, {}
    for _, k in ipairs(H.keys_sorted(cells)) do
      local x, y = unxy(k)
      local px, n = px_of(x, y)
      if n > 0 then
        local m = art:metatile(x, y)
        if shape[m] == nil then shape[m] = px end
      else
        bare[#bare + 1] = k
      end
    end
    for _, k in ipairs(bare) do
      local x, y = unxy(k)
      local px = shape[art:metatile(x, y)]
      if px then fill(x, y, px) end
    end
    if M.LEDGE_FIXES and M._is_cave(lid) then
      local full, fulln = {}, {}
      for k in cells:items() do
        local x, y = unxy(k)
        local m = art:metatile(x, y)
        local px, n = px_of(x, y)
        if n > (fulln[m] or 0) then full[m], fulln[m] = px, n end
      end
      for k in cells:items() do
        local x, y = unxy(k)
        local m = art:metatile(x, y)
        local whole, wn = full[m] or {}, fulln[m] or 0
        local px, n = px_of(x, y)
        local sub = n < wn
        if sub then
          for p in pairs(px) do if not whole[p] then sub = false; break end end
        end
        if sub and n < M.LIP_SCRAP * wn then fill(x, y, whole) end
      end
      for k, dirs in cells:items() do
        if #dirs == 1 then
          local x, y = unxy(k)
          local dx, dy = dirs[1][1], dirs[1][2]
          if cells:has(xy(x - dy, y - dx)) and cells:has(xy(x + dy, y + dx)) then
            for a = 0, 15 do
              local line = {}
              local n = 0
              for b = 0, 15 do
                local q
                if dx ~= 0 then q = xy(x * 16 + a, y * 16 + b) else q = xy(x * 16 + b, y * 16 + a) end
                line[#line + 1] = q
                if lip[q] then n = n + 1 end
              end
              if M.LIP_LINE * 16 <= n and n < 16 then
                for _, q in ipairs(line) do lip[q] = true end
              end
            end
          end
        end
      end
    end
    return lip
  end

  function M.ledge_lip(lid)
    local hit = M._LIPS[lid]
    if hit == nil and S.v2 then                                              -- e3dsterr1
      hit = H.ledge_lip_v2(lid)
      M._LIPS[lid] = hit
    end
    if hit == nil then
      local art
      if gr.alias_of(lid) then art = vb.LayoutArt(lid) else art = gr.layout_art(lid) end
      hit = gr.ledge_lip(gr.open_roles(lid), art)[2]
      M._LIPS[lid] = hit
    end
    return hit
  end

  function M.ledge_level(c, pieces, flat, cell)
    if c.keep:has(cell) or not c.src:has(cell) then return nil end
    if pieces ~= nil then
      local p = pieces:get(cell)
      if p ~= nil and p[1] == "F" then return p[2] end
      return nil
    end
    if c.kind:get(cell) == ROCK then return nil end
    return flat:get(cell)
  end

  function M.ledge_landings(c, flat)
    local function isfloor(n)
      return flat:has(n) and not c.keep:has(n) and not c:water(n)
        and (c.kind:get(n) == GROUND or c:walked(n))
    end
    local landings, seen = {}, {}
    for _, start in ipairs(H.keys_sorted(flat)) do
      if not seen[start] and isfloor(start) then
        local comp, todo = {}, { start }
        seen[start] = true
        while #todo > 0 do
          local cl = table.remove(todo)
          comp[#comp + 1] = cl
          local x, y = unxy(cl)
          for _, n in ipairs(H.four(x, y)) do
            if not seen[n] and isfloor(n) then
              seen[n] = true
              todo[#todo + 1] = n
            end
          end
        end
        local inside = {}
        for _, cl in ipairs(comp) do inside[cl] = true end
        local ins, outs, closed = {}, {}, true
        for _, cl in ipairs(comp) do
          local x, y = unxy(cl)
          for _, n in ipairs(H.four(x, y)) do
            if not inside[n] then
              local dirs = c.jumps:get(n)
              if dirs ~= nil and #dirs > 0 then
                local nx, ny = unxy(n)
                for _, d in ipairs(dirs) do
                  local dx, dy = d[1], d[2]
                  if nx + dx == x and ny + dy == y then
                    ins[#ins + 1] = xy(nx - dx, ny - dy)
                  elseif nx - dx == x and ny - dy == y then
                    outs[#outs + 1] = xy(nx + dx, ny + dy)
                  end
                end
              elseif not c.src:has(n) or c:walked(n) or c:water(n) or c.keep:has(n)
                  or c:role(n) == "stair" then
                closed = false
              end
            end
          end
          if not closed then break end
        end
        if closed and #ins > 0 and #outs > 0 then
          local snapshot = {}
          for i = 1, #comp do snapshot[i] = comp[i] end
          for _, cl in ipairs(snapshot) do
            local x, y = unxy(cl)
            for _, n in ipairs(H.four(x, y)) do
              if not (inside[n] or not flat:has(n) or c.keep:has(n) or c.kind:get(n) ~= UNKNOWN
                  or c:walked(n) or c:role(n) == "stair" or c:house(n)) then
                local nx, ny = unxy(n)
                local all = true
                for _, m in ipairs(H.four(nx, ny)) do
                  if not (inside[m] or c.jumps:has(m) or c.kind:get(m) == ROCK) then all = false; break end
                end
                if all then
                  inside[n] = true
                  comp[#comp + 1] = n
                end
              end
            end
          end
          landings[#landings + 1] = { comp, ins, outs }
        end
      end
    end
    local out = pyx.odict()
    for _ = 1, 8 do
      local moved = false
      for _, L in ipairs(landings) do
        local comp, ins, outs = L[1], L[2], L[3]
        local hi, lo = {}, {}
        for _, n in ipairs(ins) do
          local v = M.ledge_level(c, nil, flat, n)
          if v ~= nil then hi[#hi + 1] = v end
        end
        for _, n in ipairs(outs) do
          local v = M.ledge_level(c, nil, flat, n)
          if v ~= nil then lo[#lo + 1] = v end
        end
        if #hi > 0 and #lo > 0 then
          local mhi, mlo = hi[1], lo[1]
          for i = 2, #hi do if hi[i] > mhi then mhi = hi[i] end end
          for i = 2, #lo do if lo[i] < mlo then mlo = lo[i] end end
          if not (mhi <= mlo + 0.5) then
            local v = (mhi + mlo) / 2.0
            for _, cl in ipairs(comp) do
              if abs(flat:get(cl) - v) > 0.01 then
                flat:set(cl, v)
                out:set(cl, v)
                moved = true
              end
            end
          end
        end
      end
      if not moved then break end
    end
    return out
  end

  -- 3410f93 ledge_drawn(c, cell): has the ledge cell its lip drawn?        -- e3dsterr1
  function M.ledge_drawn(c, cell)                                            -- e3dsterr1
    local s = c.src:get(cell)
    local lip = M.ledge_lip(s[1])
    local x, y = s[2], s[3]
    for j = 0, 15 do
      for i = 0, 15 do
        if lip[xy(x * 16 + i, y * 16 + j)] then return true end
      end
    end
    return false
  end

  -- 3410f93 ledge_sides after the first readings (out, its sorted cells):   -- e3dsterr1
  -- spread beside (never behind / in front along a chain), a corner's top,
  -- chains of ledges sharing one drop, marks moving the other end too.
  function H.ledge_sides_v2(c, out, cells, marks)                            -- e3dsterr1
    local function only(n, d)
      local dirs = c.jumps:get(n)
      return dirs ~= nil and #dirs == 1 and dirs[1][1] == d[1] and dirs[1][2] == d[2]
    end
    local function chained(a, b, d) return only(a, d) and only(b, d) end
    local function spread(last)
      for _ = 1, 64 do
        local changed = false
        for _, cell in ipairs(cells) do
          local x, y = unxy(cell)
          for d, hl in out:get(cell):items() do
            for k = 1, 2 do
              if hl[k] == false then
                for _, n in ipairs(H.four(x, y)) do
                  local nx, ny = unxy(n)
                  if not (abs(nx - x) == abs(d[1]) and abs(ny - y) == abs(d[2]) and chained(cell, n, d)) then
                    local wn = out:get(n)
                    local v = wn and wn:get(d)
                    if v ~= nil and v[k] ~= false then
                      hl[k] = v[k]
                      changed = true
                      break
                    end
                    if M.LEDGE_FIXES and k == 1 and last and wn ~= nil and wn:len() > 1 then
                      local top
                      for _, o in wn:items() do
                        if o[1] ~= false then top = o[1]; break end
                      end
                      if top ~= nil then
                        hl[k] = top
                        changed = true
                        break
                      end
                    end
                  end
                end
              end
            end
          end
        end
        if not changed then break end
      end
    end
    spread(false)
    spread(true)
    local chains = {}
    for _, cell in ipairs(cells) do
      local x, y = unxy(cell)
      for d in out:get(cell):items() do
        if only(cell, d) and not chained(xy(x - d[1], y - d[2]), cell, d) then
          local chain = { cell }
          while true do
            local lx, ly = unxy(chain[#chain])
            local nxt = xy(lx + d[1], ly + d[2])
            if not chained(chain[#chain], nxt, d) then break end
            chain[#chain + 1] = nxt
          end
          if #chain > 1 then chains[#chains + 1] = { d, chain } end
        end
      end
    end
    for _, dc in ipairs(chains) do
      local d, chain = dc[1], dc[2]
      local hi, lo = out:get(chain[1]):get(d)[1], out:get(chain[#chain]):get(d)[2]
      if hi ~= false and lo ~= false then
        local drawn, nd = {}, 0
        for _, n in ipairs(chain) do
          if M.ledge_drawn(c, n) then drawn[n] = true; nd = nd + 1 end
        end
        if nd == 0 then
          for _, n in ipairs(chain) do drawn[n] = true end
          nd = #chain
        end
        local v = hi
        for _, n in ipairs(chain) do
          local top = v
          if drawn[n] then v = v - (hi - lo) / nd end
          out:get(n):set(d, { top, v })
        end
      end
    end
    if marks ~= nil then
      for cell, m in marks:items() do
        local w = out:get(cell)
        if w ~= nil then
          for _, hl in w:items() do
            if m.level ~= nil then
              hl[1] = m.level
              if m.foot == nil and hl[2] ~= false and hl[2] > hl[1] then hl[2] = hl[1] end
            end
            if m.foot ~= nil then
              hl[2] = m.foot
              if m.level == nil and hl[1] ~= false and hl[1] < hl[2] then hl[1] = hl[2] end
            end
          end
        end
      end
    end
    local function mark(cell, key)
      local m = marks ~= nil and marks:get(cell) or nil
      return m ~= nil and m[key] ~= nil
    end
    for _, dc in ipairs(chains) do
      local d, chain = dc[1], dc[2]
      for i = 1, #chain - 1 do
        local a, b = chain[i], chain[i + 1]
        if mark(b, "level") and not mark(a, "foot") then
          out:get(a):get(d)[2] = out:get(b):get(d)[1]
        elseif mark(a, "foot") and not mark(b, "level") then
          out:get(b):get(d)[1] = out:get(a):get(d)[2]
        end
      end
    end
    return out
  end

  function M.ledge_sides(c, pieces, flat, marks)
    local out = pyx.odict()
    for cell, dirs in c.jumps:items() do
      local x, y = unxy(cell)
      local w = pyx.odict()
      for _, d in ipairs(dirs) do
        w:set(d, { H.nz(M.ledge_level(c, pieces, flat, xy(x - d[1], y - d[2]))),
                   H.nz(M.ledge_level(c, pieces, flat, xy(x + d[1], y + d[2]))) })
      end
      out:set(cell, w)
    end
    local cells = H.keys_sorted(out)
    if S.v2 then return H.ledge_sides_v2(c, out, cells, marks) end           -- e3dsterr1
    for _ = 1, 64 do
      local changed = false
      for _, cell in ipairs(cells) do
        local x, y = unxy(cell)
        for d, hl in out:get(cell):items() do
          for k = 1, 2 do
            if hl[k] == false then
              for _, n in ipairs(H.four(x, y)) do
                local wn = out:get(n)
                local v = wn and wn:get(d)
                if v ~= nil and v[k] ~= false then
                  hl[k] = v[k]
                  changed = true
                  break
                end
              end
            end
          end
        end
      end
      if not changed then break end
    end
    if marks ~= nil then
      for cell, m in marks:items() do
        local w = out:get(cell)
        if w ~= nil then
          for _, hl in w:items() do
            if m.level ~= nil then hl[1] = m.level end
            if m.foot ~= nil then hl[2] = m.foot end
          end
        end
      end
    end
    return out
  end

  function M.step_grid(lip, x, y, sides)
    local dirs = sides:keys()
    local LW = gr.LIP_WIDTH
    local grid = {}
    for j = 0, N do
      local row = {}
      for i = 0, N do
        local reads = gr.ledge_reads(lip, x, y, dirs, i, j)
        local on, front, behind = {}, {}, {}
        for _, r in ipairs(reads) do
          local hl = sides:get({ r[3], r[4] })
          local hi, lo = hl[1], hl[2]
          local f, b = r[5], r[6]
          if S.v2 and H.truthy(b) and not H.truthy(f) then                   -- e3dsterr1
            local bx, by = r[1] - r[3], r[2] - r[4]
            if not (x * 16 <= bx and bx < x * 16 + 16 and y * 16 <= by and by < y * 16 + 16) then
              b = 0       -- the lip behind is the ledge behind's (two cells deep)
            end
          end
          if H.truthy(f) then
            on[#on + 1] = lo + (hi - lo) * math.min(f, LW) / LW
          elseif H.truthy(b) then
            front[#front + 1] = lo
          else
            behind[#behind + 1] = hi
          end
        end
        local v
        if #on > 0 and #front == 0 and #behind == 0 then
          v = on[1]
          for k = 2, #on do if on[k] < v then v = on[k] end end
        elseif #front > 0 then
          v = front[1]
          for k = 2, #front do if front[k] < v then v = front[k] end end
        else
          local all = {}
          for k = 1, #on do all[#all + 1] = on[k] end
          for k = 1, #behind do all[#all + 1] = behind[k] end
          v = all[1]
          for k = 2, #all do if all[k] > v then v = all[k] end end
        end
        row[i + 1] = 2 * py.round(v / 2.0)
      end
      grid[j + 1] = row
    end
    if S.v2 and M.LEDGE_FIXES and #dirs == 1 then                            -- e3dsterr1
      -- jumped one way, the step falls alike all across the cell: each line
      -- along a toothed lip takes the height most of its points read
      local dx, dy = dirs[1][1], dirs[1][2]
      local lo = 2 * py.round(sides:get({ dx, dy })[2] / 2.0)
      for k = 0, N do
        local line = {}
        for m = 0, N do
          if dy ~= 0 then line[m + 1] = grid[k + 1][m + 1] else line[m + 1] = grid[m + 1][k + 1] end
        end
        local count, firsts = {}, {}
        for _, a in ipairs(line) do
          if count[a] == nil then count[a] = 0; firsts[#firsts + 1] = a end
          count[a] = count[a] + 1
        end
        local v, vn
        for _, a in ipairs(firsts) do
          if vn == nil or count[a] > vn then v, vn = a, count[a] end
        end
        local up, down = true, true
        for m = 1, N do
          local d = line[m + 1] - line[m]
          if d ~= 0 then
            if not (d > 0) then up = false end
            if not (d < 0) then down = false end
          end
        end
        local wavy = not (up or down)
        for m = 0, N do
          if wavy or (line[m + 1] <= lo and lo < v) then
            if dy ~= 0 then grid[k + 1][m + 1] = v else grid[m + 1][k + 1] = v end
          end
        end
      end
    end
    return grid
  end

  -- 3410f93 berm_grid(lip, x, y, dirs, level) -> grid, front (a plain       -- e3dsterr1
  -- {[j * 8 + i] = true} of the lattice points in front of its lip)
  function M.berm_grid(lip, x, y, dirs, level)                               -- e3dsterr1
    local grid, front = {}, {}
    local LB = gr.LIP_BACK
    for j = 0, N do
      local row = {}
      for i = 0, N do
        local reads = gr.ledge_reads(lip, x, y, dirs, i, j)
        local v = 0.0
        local allf, frontish = true, false
        for _, r in ipairs(reads) do
          if not H.truthy(r[5]) then allf = false end
          if H.truthy(r[6]) and not H.truthy(r[5]) then frontish = true end
        end
        if allf then
          local mn
          for _, r in ipairs(reads) do
            local hgt = gr.lip_height(r[5])
            if mn == nil or hgt < mn then mn = hgt end
          end
          if mn ~= nil then v = mn end
        elseif frontish then
          front[j * 8 + i] = true
        else
          for _, r in ipairs(reads) do
            local sx, sy, dx, dy = r[1], r[2], r[3], r[4]
            local k
            for kk = 0, LB - 1 do
              if lip[xy(sx + kk * dx, sy + kk * dy)] then k = kk; break end
            end
            if k ~= nil then
              local top = gr.lip_height(gr.lip_run(lip, sx + k * dx, sy + k * dy, dx, dy))
              local t = top * (1.0 - k / LB)
              if t > v then v = t end
            end
          end
        end
        row[i + 1] = level + 2 * py.round(v / 2.0)
      end
      grid[j + 1] = row
    end
    return grid, front
  end

  -- meet_edges' sides: {dx, dy, points}
  H.MEET = {}
  do
    local W, E, No, So = {}, {}, {}, {}
    for k = 0, N do
      W[#W + 1] = { 0, k }
      E[#E + 1] = { N, k }
      No[#No + 1] = { k, 0 }
      So[#So + 1] = { k, N }
    end
    H.MEET = { { -1, 0, W }, { 1, 0, E }, { 0, -1, No }, { 0, 1, So } }
  end

  function M.meet_edges(c, pieces, cell, grid)
    local x, y = unxy(cell)
    local want, order = {}, {}
    local v2 = S.v2 and M.LEDGE_FIXES                                        -- e3dsterr1
    local high = S.v2 and H.gmax(grid) or nil                                -- e3dsterr1
    for _, s in ipairs(H.MEET) do
      local dx, dy = s[1], s[2]
      local n = xy(x + dx, y + dy)
      local p = pieces:get(n)
      if not c.keep:has(n) and pieces:has(n)
          and not (v2 and p[1] == "F" and p[2] > high + 0.5) then             -- e3dsterr1
        local g = M.piece_grid(p[1], p[2])
        for _, pt in ipairs(s[3]) do
          local i, j = pt[1], pt[2]
          local v = g[j - dy * N + 1][i - dx * N + 1]
          -- (3410f93: a face north falling lower than the step's back stands
          -- behind the step)                                                -- e3dsterr1
          if not (S.v2 and dy < 0 and v < grid[j + 1][i + 1]) then
            local k = j * 8 + i
            local vs = want[k]
            if vs == nil then vs = {}; want[k] = vs; order[#order + 1] = k end
            vs[#vs + 1] = v
          end
        end
      end
    end
    for _, k in ipairs(order) do
      local i, j = k % 8, floor(k / 8)
      local cur = grid[j + 1][i + 1]
      local best, bd
      for _, v in ipairs(want[k]) do
        local d = abs(v - cur)
        if bd == nil or d < bd then best, bd = v, d end
      end
      grid[j + 1][i + 1] = best
    end
  end

  H.D4B = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }

  function M.lay_ledges(c, pieces, flat, kept, cuts, marks)
    local sides = M.ledge_sides(c, pieces, flat, marks)
    local steps, uphill = pyx.xyset(), pyx.xyset()
    if pieces ~= nil then
      for cell, ways in sides:items() do
        local any = false
        for _, hl in ways:items() do
          if hl[1] ~= false and hl[2] ~= false and hl[1] - hl[2] > 0.5 then any = true; break end
        end
        if any then
          local x, y = unxy(cell)
          for _, nk in ipairs({ { xy(x - 1, y), "vSW" }, { xy(x + 1, y), "vSE" } }) do
            local n, kind = nk[1], nk[2]
            local nx, ny = unxy(n)
            local p, below = pieces:get(n), pieces:get(xy(nx, ny + 1))
            if p ~= nil and p[1] == kind and c.kind:get(n) == ROCK and not c.keep:has(n)
                and not (marks ~= nil and marks:has(n)) and below ~= nil and below[1] == "F"
                and abs(below[2] - (p[2] - LEVEL)) < 0.5 then
              pieces:set(n, { "S", p[2] })
            end
          end
        end
      end
    end
    for cell, ways in sides:items() do
      local known, kd = {}, {}
      for d, hl in ways:items() do
        if hl[1] ~= false and hl[2] ~= false then
          known[#known + 1] = hl
          kd[pyx.key(d)] = true
        end
      end
      if #known > 0 then
        for _, hl in ipairs(known) do
          if hl[1] < hl[2] - 0.5 then
            uphill:add(cell)
            -- 3410f93: level at the side it is jumped from                  -- e3dsterr1
            if S.v2 then hl[2] = hl[1] else hl[1] = hl[2] end
          end
        end
        local level = true
        for _, hl in ipairs(known) do
          if abs(hl[1] - hl[2]) > 0.5 then level = false; break end
        end
        if level then
          local lo = known[1][2]
          for k = 2, #known do if known[k][2] < lo then lo = known[k][2] end end
          local d = 0
          if kept:has(cell) then d = lo - H.gmin(kept:get(cell)) end
          if abs(d) >= LEVEL / 2 then
            kept:set(cell, H.gshift(kept:get(cell), d))
            if cuts:has(cell) then cuts:set(cell, H.cutshift(cuts:get(cell), d)) end
          end
          if S.v2 and kept:has(cell) then                                    -- e3dsterr1
            -- the generator's ground left standing off the land in front of
            -- its lip: raised again off its drawing on that land, no wall
            local src = c.src:get(cell)
            local x0, y0 = unxy(cell)
            local g, front = M.berm_grid(M.ledge_lip(src[1]), src[2], src[3], ways:keys(), lo)
            local kg = kept:get(cell)
            local off = false
            for k in pairs(front) do
              if abs(kg[floor(k / 8) + 1][k % 8 + 1] - lo) > gr.LIP then off = true; break end
            end
            if off then
              for j = 0, N do
                for i = 0, N do
                  local xs = i == 0 and { x0 - 1, x0 } or (i == N and { x0, x0 + 1 } or { x0 })
                  local ys = j == 0 and { y0 - 1, y0 } or (j == N and { y0, y0 + 1 } or { y0 })
                  local all = true
                  for _, a in ipairs(xs) do
                    for _, b in ipairs(ys) do
                      if not c.jumps:has(xy(a, b)) then all = false end
                    end
                  end
                  if not all then g[j + 1][i + 1] = lo end
                end
              end
              kept:set(cell, g)
              if cuts:has(cell) then
                local r = cuts:get(cell)
                cuts:set(cell, { r[1], lo, r[3], 0xFFFF, 255, r[6] })
              end
            end
          end
        else
          for _, d in ipairs(ways:keys()) do
            if not kd[pyx.key(d)] then
              local v = known[1]
              ways:set(d, { v[1], v[2] })
            end
          end
          local src = c.src:get(cell)
          local g = M.step_grid(M.ledge_lip(src[1]), src[2], src[3], ways)
          kept:set(cell, g)
          if pieces ~= nil then M.meet_edges(c, pieces, cell, g) end
          steps:add(cell)
          if cuts:has(cell) then cuts:del(cell) end
        end
      end
    end
    local sl = steps:list()
    table.sort(sl)
    for _, cell in ipairs(sl) do
      if #c.jumps:get(cell) >= 2 then
        local src = c.src:get(cell)
        local g = M.corner_grid(c, M.ledge_lip(src[1]), cell, kept, pieces, flat)
        if g ~= nil then
          kept:set(cell, g)
          if pieces ~= nil then M.meet_edges(c, pieces, cell, g) end
        end
        local x, y = unxy(cell)
        local arms, arm_list = {}, {}                                        -- e3dsterr1
        for _, d in ipairs(H.D4B) do
          local dx, dy = d[1], d[2]
          local n = xy(x + dx, y + dy)
          local jn = c.jumps:get(n)
          if kept:has(n) and jn ~= nil and #jn == 1 then
            local kc, kn = kept:get(cell), kept:get(n)
            for k = 0, N do
              local i, j
              if dx ~= 0 then
                i, j = (dx > 0 and N or 0), k
              else
                i, j = k, (dy > 0 and N or 0)
              end
              kc[j + 1][i + 1] = kn[j - dy * N + 1][i - dx * N + 1]
            end
            arms[dx .. "," .. dy] = n                                        -- e3dsterr1
            arm_list[#arm_list + 1] = d                                      -- e3dsterr1
          end
        end
        if S.v2 and M.LEDGE_FIXES then H.corner_fixes(c, pieces, kept, cell, arms, arm_list) end  -- e3dsterr1
      end
    end
    if S.v2 and M.LEDGE_FIXES then H.elbows(c, pieces, kept, steps, marks) end  -- e3dsterr1
    return { sides = sides, steps = steps, uphill = uphill }
  end

  -- 3410f93 lay_ledges, a corner's step after its arms (LEDGE_FIXES):       -- e3dsterr1
  -- the face goes on through a corner against it; an inner corner of a
  -- cave stands no higher than both arms' edges across from it.
  function H.corner_fixes(c, pieces, kept, cell, arms, arm_list)             -- e3dsterr1
    local x, y = unxy(cell)
    local src = c.src:get(cell)
    if pieces ~= nil then
      local g = kept:get(cell)
      for _, dx in ipairs({ -1, 1 }) do
        local n = xy(x + dx, y)
        local p = pieces:get(n)
        if not (c.keep:has(n) or c.jumps:has(n) or p == nil or p[1] ~= "S" or arms[dx .. ",0"] ~= nil) then
          local pg = M.piece_grid(p[1], p[2])
          local face, want, far = {}, {}, {}
          for j = 1, N + 1 do
            face[j] = g[j][dx < 0 and 1 or N + 1]
            want[j] = pg[j][dx < 0 and N + 1 or 1]
            far[j] = g[j][dx < 0 and N + 1 or 1]
          end
          local same = true
          for j = 1, N + 1 do if face[j] ~= want[j] then same = false; break end end
          local mx0, mnN = g[1][1], g[N + 1][1]
          for i = 2, N + 1 do
            if g[1][i] > mx0 then mx0 = g[1][i] end
            if g[N + 1][i] < mnN then mnN = g[N + 1][i] end
          end
          if same and face[1] == mx0 and face[N + 1] == mnN and not (face[1] - face[N + 1] < LEVEL / 2) then
            for j = 2, N do
              for i = 2, N do
                g[j][i] = math.min(g[1][i], math.max(face[j], math.min(far[j], g[N + 1][i])))
              end
            end
            break
          end
        end
      end
    end
    local ew, ns = {}, {}
    for _, d in ipairs(arm_list) do
      if d[1] ~= 0 then ew[#ew + 1] = d end
      if d[2] ~= 0 then ns[#ns + 1] = d end
    end
    if M._is_cave(src[1]) and #ew == 1 and #ns == 1 then
      local ia = (ew[1][1] > 0 and N or 0) + 1
      local jb = (ns[1][2] > 0 and N or 0) + 1
      local g = kept:get(cell)
      local emn, emx
      for j = 1, N + 1 do
        local v = g[j][ia]
        if emn == nil or v < emn then emn = v end
        if emx == nil or v > emx then emx = v end
      end
      for i = 1, N + 1 do
        local v = g[jb][i]
        if v < emn then emn = v end
        if v > emx then emx = v end
      end
      if g[jb][ia] <= emn and g[jb][ia] < emx - 0.5 then
        for j = 2, N do
          for i = 2, N do
            g[j][i] = math.min(g[j][i], math.max(g[j][ia], g[jb][i]))
          end
        end
      end
    end
  end

  -- 3410f93 lay_ledges' elbows (LEDGE_FIXES): a ledge whose back is another  -- e3dsterr1
  -- ledge's end takes that ledge's edge as its top, falling as its run does
  function H.elbows(c, pieces, kept, steps, marks)                           -- e3dsterr1
    local sl = steps:list()
    table.sort(sl)
    local function edge_of(g, e, at_far)
      -- [g[k][i] for k] (e[1] ~= 0, column i) or [g[j][k] for k] (row j)
      local out = {}
      for k = 0, N do
        if e[1] ~= 0 then
          local i = (e[1] > 0) == at_far and N or 0
          out[k + 1] = g[k + 1][i + 1]
        else
          local j = (e[2] > 0) == at_far and N or 0
          out[k + 1] = g[j + 1][k + 1]
        end
      end
      return out
    end
    for _, cell in ipairs(sl) do
      local jc = c.jumps:get(cell)
      local m = marks ~= nil and marks:get(cell) or nil
      if #jc == 1 and not (m ~= nil and m.level ~= nil) then
        local d = jc[1]
        local cx, cy = unxy(cell)
        local a = xy(cx - d[1], cy - d[2])
        local ja = c.jumps:get(a)
        if steps:has(a) and #ja == 1 then
          local e = ja[1]
          local b = xy(cx + e[1], cy + e[2])
          local jb = c.jumps:get(b)
          if e[1] * d[1] + e[2] * d[2] == 0 and steps:has(b) and #jb == 1
              and jb[1][1] == d[1] and jb[1][2] == d[2] then
            local top = edge_of(kept:get(a), d, true)
            local run = edge_of(kept:get(b), e, false)
            local hi, lo = run[1], run[1]
            for k = 2, N + 1 do
              if run[k] > hi then hi = run[k] end
              if run[k] < lo then lo = run[k] end
            end
            if not (hi - lo < 0.5) then
              local fall = {}
              for k = 1, N + 1 do fall[k] = (hi - run[k]) / (hi - lo) end
              local back = fall
              local n = xy(cx - e[1], cy - e[2])
              if pieces ~= nil and pieces:has(n) and not c.keep:has(n) then
                local p = pieces:get(n)
                local g = edge_of(M.piece_grid(p[1], p[2]), e, true)
                local gmx, gmn = g[1], g[1]
                for k = 2, N + 1 do
                  if g[k] > gmx then gmx = g[k] end
                  if g[k] < gmn then gmn = g[k] end
                end
                local t0 = top[(e[1] + e[2] > 0) and 1 or N + 1]
                if abs(gmx - t0) < 0.5 and abs(gmn - lo) < 0.5 then
                  back = {}
                  for k = 1, N + 1 do back[k] = (gmx - g[k]) / (gmx - lo) end
                end
              end
              local grid = {}
              for j = 0, N do
                local row = {}
                for i = 0, N do
                  local ka, kb
                  if d[1] ~= 0 then ka, kb = j, i else ka, kb = i, j end
                  local s = (e[1] + e[2] > 0) and ka / N or 1.0 - ka / N
                  local v = top[ka + 1] + (lo - top[ka + 1]) * (back[kb + 1] * (1.0 - s) + fall[kb + 1] * s)
                  row[i + 1] = 2 * py.round(v / 2.0)
                end
                grid[j + 1] = row
              end
              for k = 0, N do
                local i, j
                if d[1] ~= 0 then i, j = (d[1] > 0 and 0 or N), k else i, j = k, (d[2] > 0 and 0 or N) end
                grid[j + 1][i + 1] = top[k + 1]
              end
              for k = 0, N do
                local i, j
                if e[1] ~= 0 then i, j = (e[1] > 0 and N or 0), k else i, j = k, (e[2] > 0 and N or 0) end
                grid[j + 1][i + 1] = run[k + 1]
              end
              kept:set(cell, grid)
              if pieces ~= nil then M.meet_edges(c, pieces, cell, grid) end
            end
          end
        end
      end
    end
  end

  function M.corner_grid(c, lip, cell, kept, pieces, flat)
    local src = c.src:get(cell)
    local ox, oy = src[2] * 16, src[3] * 16
    local on_lip, comp = {}, {}
    for j = 0, 15 do
      for i = 0, 15 do on_lip[j * 16 + i] = lip[xy(ox + i, oy + j)] and true or false end
    end
    local regions = {}
    for j0 = 0, 15 do
      for i0 = 0, 15 do
        if not on_lip[j0 * 16 + i0] and comp[j0 * 16 + i0] == nil then
          local k = #regions
          local todo, px = { { i0, j0 } }, {}
          comp[j0 * 16 + i0] = k
          while #todo > 0 do
            local p = table.remove(todo)
            px[#px + 1] = p
            local i, j = p[1], p[2]
            for _, ab in ipairs({ { i - 1, j }, { i + 1, j }, { i, j - 1 }, { i, j + 1 } }) do
              local a, b = ab[1], ab[2]
              if a >= 0 and a < 16 and b >= 0 and b < 16 and not on_lip[b * 16 + a] and comp[b * 16 + a] == nil then
                comp[b * 16 + a] = k
                todo[#todo + 1] = { a, b }
              end
            end
          end
          regions[k + 1] = px
        end
      end
    end
    local x, y = unxy(cell)
    local function across(dx, dy, k)
      local n = xy(x + dx, y + dy)
      local g
      if kept:has(n) then
        g = kept:get(n)
      elseif pieces ~= nil and pieces:has(n) then
        local p = pieces:get(n)
        g = M.piece_grid(p[1], p[2])
      elseif flat:has(n) and not c.keep:has(n) then
        return flat:get(n)
      else
        return nil
      end
      if dx > 0 then return g[k + 1][1] end
      if dx < 0 then return g[k + 1][N + 1] end
      if dy > 0 then return g[1][k + 1] end
      return g[N + 1][k + 1]
    end
    local level = {}           -- [k + 1] = level or false
    for r, px in ipairs(regions) do
      local vs = {}
      for _, p in ipairs(px) do
        local i, j = p[1], p[2]
        for _, s in ipairs({ { -1, 0, i == 0 }, { 1, 0, i == 15 }, { 0, -1, j == 0 }, { 0, 1, j == 15 } }) do
          if s[3] then
            local dx, dy = s[1], s[2]
            local v = across(dx, dy, math.min(N, floor((dx ~= 0 and j or i) / 4)))
            if v ~= nil then vs[#vs + 1] = v end
          end
        end
      end
      if #vs > 0 then
        local sv = py.sorted(vs)
        level[r] = sv[floor(#sv / 2) + 1]
      else
        level[r] = false
      end
    end
    local known = {}
    for r = 1, #regions do
      if level[r] ~= false then known[#known + 1] = { r - 1, level[r] } end
    end
    if #known == 0 then return nil end
    local grid = {}
    for j = 0, N do
      local row = {}
      for i = 0, N do
        local near = pyx.set()
        for _, a in ipairs({ i * 4 - 1, i * 4 }) do
          for _, b in ipairs({ j * 4 - 1, j * 4 }) do
            if a >= 0 and a < 16 and b >= 0 and b < 16 then
              local k = comp[b * 16 + a]
              if k ~= nil and level[k + 1] ~= false then near:add(k) end
            end
          end
        end
        local v
        if near:len() > 0 then
          local vals = {}
          for k in near:iter() do vals[#vals + 1] = level[k + 1] end
          v = py.sum(vals) / near:len()
        else
          local best = pyx.odict()
          for _, kv in ipairs(known) do
            local k, lv = kv[1], kv[2]
            local d
            for _, p in ipairs(regions[k + 1]) do
              local e = abs(p[1] - i * 4 + 0.5) + abs(p[2] - j * 4 + 0.5)
              if d == nil or e < d then d = e end
            end
            if not best:has(lv) or d < best:get(lv) then best:set(lv, d) end
          end
          local items = {}
          for h, d in best:items() do items[#items + 1] = { h, d } end
          items = py.sorted(items, function(e) return e[2] end)
          local h1, d1 = items[1][1], items[1][2]
          local second = items[2] or items[1]
          local h2, d2 = second[1], second[2]
          if h1 == h2 then v = h1 else v = (h1 * d2 + h2 * d1) / (d1 + d2) end
        end
        row[i + 1] = 2 * py.round(v / 2.0)
      end
      grid[j + 1] = row
    end
    return grid
  end

  function M.lay_soil(c, pieces, kept, cuts, marks, marked)
    local starts = {}
    for cell in c.keep:iter() do
      if not c.jumps:has(cell) and kept:has(cell) then starts[#starts + 1] = cell end
    end
    table.sort(starts)
    local seen = {}
    for _, start in ipairs(starts) do
      repeat
        if seen[start] then break end
        local run, todo = {}, { start }
        seen[start] = true
        while #todo > 0 do
          local cl = table.remove(todo)
          run[#run + 1] = cl
          local x, y = unxy(cl)
          for _, n in ipairs(H.four(x, y)) do
            if c.keep:has(n) and not c.jumps:has(n) and kept:has(n) and not seen[n] then
              seen[n] = true
              todo[#todo + 1] = n
            end
          end
        end
        local cnt = pyx.odict()
        for _, cl in ipairs(run) do H.count(cnt, H.gmin(kept:get(cl))) end
        local now = H.most_common(cnt)
        local target = {}
        for _, cl in ipairs(run) do
          local m = marks:get(cl)
          if m ~= nil and m.level ~= nil then target[#target + 1] = m.level end
        end
        local want
        if #target > 0 then
          want = pyx.commonest(target)
        else
          local touch = false
          if marked ~= nil then
            for _, cl in ipairs(run) do
              local x, y = unxy(cl)
              for _, n in ipairs(H.four(x, y)) do
                if marked:has(n) then touch = true; break end
              end
              if touch then break end
            end
          end
          if not touch then break end
          local round_it = pyx.odict()
          for _, cl in ipairs(run) do
            local x, y = unxy(cl)
            for _, n in ipairs(H.four(x, y)) do
              if not c.keep:has(n) and pieces:has(n) and pieces:get(n)[1] == "F" then
                H.count(round_it, pieces:get(n)[2])
              end
            end
          end
          if round_it:len() == 0 then break end
          want = H.most_common(round_it)
        end
        if S.v2 then                                                         -- e3dsterr1
          -- a cell marked stands at its mark (its edge, soil_level)
          for _, cl in ipairs(run) do
            local m = marks:get(cl)
            local own = m ~= nil and m.level or nil
            local d
            if own ~= nil then d = own - M.soil_level(kept:get(cl)) else d = want - now end
            if not (abs(d) < 0.5) then
              kept:set(cl, H.gshift(kept:get(cl), d))
              if cuts:has(cl) then cuts:set(cl, H.cutshift(cuts:get(cl), d)) end
            end
          end
          break
        end
        local d = want - now
        if abs(d) < 0.5 then break end
        for _, cl in ipairs(run) do
          kept:set(cl, H.gshift(kept:get(cl), d))
          if cuts:has(cl) then cuts:set(cl, H.cutshift(cuts:get(cl), d)) end
        end
      until true
    end
  end

  -- 3410f93 soil_level(grid): the level a cell of soil lies at, its edge's   -- e3dsterr1
  function M.soil_level(grid)                                                -- e3dsterr1
    local cnt = pyx.odict()
    for j = 0, N do
      for i = 0, N do
        if i == 0 or i == N or j == 0 or j == N then H.count(cnt, grid[j + 1][i + 1]) end
      end
    end
    return (H.most_common(cnt))
  end

  function M.faces_at_landings(c, pieces, grids, steps, sides)               -- e3dsterr1 (+sides)
    if steps ~= nil then
      for cell in steps:iter() do
        local x, y = unxy(cell)
        for _, dd in ipairs(H.D4B) do
          local dx, dy = dd[1], dd[2]
          local n = xy(x + dx, y + dy)
          local q = pieces:get(n)
          if not (c.keep:has(n) or q == nil or q[1] ~= "F" or not grids:has(n)) then
            local s = grids:get(cell)
            if not (abs((q[2] - H.gmin(s)) / LEVEL % 1 - 0.5) > 0.1) then
              local g = H.gcopy(grids:get(n))
              for k = 0, N do
                local i, j
                if dx ~= 0 then
                  i, j = (dx > 0 and 0 or N), k
                else
                  i, j = k, (dy > 0 and 0 or N)
                end
                g[j + 1][i + 1] = s[j + dy * N + 1][i + dx * N + 1]
              end
              grids:set(n, g)
            end
          end
        end
      end
    end
    for cell in pieces:items() do
      if not (c.keep:has(cell) or c.kind:get(cell) ~= ROCK or not grids:has(cell)) then
        local g = H.gcopy(grids:get(cell))
        grids:set(cell, g)
        local top, foot = H.gmax(g), H.gmin(g)
        local x, y = unxy(cell)
        for _, di in ipairs({ { -1, 0 }, { 1, N } }) do
          local n = xy(x + di[1], y)
          local i = di[2]
          local q = pieces:get(n)
          if not (c.keep:has(n) or q == nil or q[1] ~= "F" or not (foot + 0.5 < q[2] and q[2] < top - 0.5)
              or abs((q[2] - foot) / LEVEL % 1 - 0.5) > 0.1) then
            for j = 0, N do
              if q[2] < g[j + 1][i + 1] then g[j + 1][i + 1] = q[2] end
            end
          end
        end
      end
    end
    if S.v2 then H.faces_at_landings_v2(c, pieces, grids, steps, sides) end  -- e3dsterr1
  end

  -- 3410f93 faces_at_landings' new passes: a face whose foot stands on      -- e3dsterr1
  -- ground half way down it falls to that ground; its end against the top
  -- it stands out of; a ledge's edge over a lower ledge lying flat.
  function H.faces_at_landings_v2(c, pieces, grids, steps, sides)            -- e3dsterr1
    local function in_steps(n) return steps ~= nil and steps:has(n) end
    local FOOT = { W = { -1, 0 }, E = { 1, 0 }, S = { 0, 1 } }
    local moved = {}
    for cell, p in pieces:items() do
      local fs = FOOT[p[1]]
      if fs and not c.keep:has(cell) and grids:has(cell) then
        local dx, dy = fs[1], fs[2]
        local cx, cy = unxy(cell)
        local n = xy(cx + dx, cy + dy)
        local q = pieces:get(n)
        local g = grids:get(cell)
        local top, foot = H.gmax(g), H.gmin(g)
        if not (top - foot < 0.5) then
          local function half(v)
            return v ~= nil and foot + 0.5 < v and v < top - 0.5
              and abs((v - foot) / LEVEL % 1 - 0.5) <= 0.1
          end
          local base
          local sn = sides ~= nil and sides:get(n) or nil
          if in_steps(n) and grids:has(n) and sn ~= nil and sn:len() > 0 then
            local ml
            for _, hl in sn:items() do
              if hl[2] ~= false and (ml == nil or hl[2] < ml) then ml = hl[2] end
            end
            base = (ml ~= nil and half(ml)) and ml or foot
          elseif q ~= nil and q[1] == "F" and not c.keep:has(n) and grids:has(n) and half(q[2]) then
            base = foot
          elseif c.jumps:has(n) and grids:has(n) then
            base = foot
          end
          if base ~= nil then
            local ng = grids:get(n)
            local function at(k)
              local e
              if dx ~= 0 then e = ng[k + 1][(dx < 0 and N or 0) + 1] else e = ng[1][k + 1] end
              if e >= top - 0.5 then return base end
              if foot - LEVEL / 2 - 0.5 <= e and e < foot - 0.5 and c.jumps:has(n) then return e end
              if in_steps(n) or not c.jumps:has(n) then return math.max(base, e) end
              return base
            end
            local feet, same = {}, true
            for k = 0, N do
              feet[k + 1] = at(k)
              if abs(feet[k + 1] - foot) > 0.5 then same = false end
            end
            if not same then
              local out = {}
              for j = 1, N + 1 do
                local row, o = g[j], {}
                for i = 1, N + 1 do
                  local f = dx ~= 0 and feet[j] or feet[i]
                  o[i] = f + (row[i] - foot) * (top - f) / (top - foot)
                end
                out[j] = o
              end
              grids:set(cell, out)
              moved[#moved + 1] = cell
            end
          end
        end
      end
    end
    for _, cell in ipairs(moved) do
      local x, y = unxy(cell)
      local s = grids:get(cell)
      for _, dd in ipairs(H.D4B) do
        local dx, dy = dd[1], dd[2]
        local n = xy(x + dx, y + dy)
        if in_steps(n) and grids:has(n) then
          local g = H.gcopy(grids:get(n))
          grids:set(n, g)
          for k = 0, N do
            local i, j
            if dx ~= 0 then i, j = (dx > 0 and 0 or N), k else i, j = k, (dy > 0 and 0 or N) end
            local v = s[j + dy * N + 1][i + dx * N + 1]
            if v > g[j + 1][i + 1] then g[j + 1][i + 1] = v end
          end
        end
      end
    end
    for _, cell in ipairs(moved) do
      local p = pieces:get(cell)
      if p[1] == "W" or p[1] == "E" then
        local x, y = unxy(cell)
        local fdx = FOOT[p[1]][1]
        local fi = fdx < 0 and 0 or N
        local s = grids:get(cell)
        local top = H.gmax(s)
        for _, dy in ipairs({ -1, 1 }) do
          local t = xy(x, y + dy)
          local q = pieces:get(t)
          local r, tr
          if dy < 0 then r, tr = 0, N else r, tr = N, 0 end
          local srmin = s[r + 1][1]
          for i = 2, N + 1 do if s[r + 1][i] < srmin then srmin = s[r + 1][i] end end
          if not (q == nil or q[1] ~= "F" or c.keep:has(t) or not grids:has(t)
                  or H.gmin(grids:get(t)) < top - 0.5 or srmin >= top - 0.5) then
            local g = H.gcopy(grids:get(t))
            grids:set(t, g)
            for i = 0, N do
              if s[r + 1][i + 1] < g[tr + 1][i + 1] then g[tr + 1][i + 1] = s[r + 1][i + 1] end
            end
            local v = s[r + 1][fi + 1]
            local o = N - fi
            local d, f = xy(x + fdx, y + dy), xy(x + fdx, y)
            local qd = pieces:get(d)
            if qd ~= nil and qd[1] == "F" and not c.keep:has(d) and grids:has(d) then
              local gd = H.gcopy(grids:get(d))
              grids:set(d, gd)
              if v < gd[tr + 1][o + 1] then gd[tr + 1][o + 1] = v end
            end
            if in_steps(f) and grids:has(f) then
              local gf = H.gcopy(grids:get(f))
              grids:set(f, gf)
              gf[r + 1][o + 1] = v
            end
          end
        end
      end
    end
    if steps ~= nil then
      local sl = steps:list()
      table.sort(sl)
      for _, cell in ipairs(sl) do
        local jc = c.jumps:get(cell)
        local nj = jc ~= nil and #jc or 0
        if (nj == 1 or nj == 2) and grids:has(cell) then
          local ways
          if nj == 2 then
            ways = jc
          else
            ways = jc[1][1] ~= 0 and { { 0, -1 }, { 0, 1 } } or { { -1, 0 }, { 1, 0 } }
          end
          local cx, cy = unxy(cell)
          for _, w in ipairs(ways) do
            local dx, dy = w[1], w[2]
            local n = xy(cx + dx, cy + dy)
            if in_steps(n) and grids:has(n) then
              local h, gc = grids:get(n), grids:get(cell)
              local own, edge = {}, {}
              for k = 0, N do
                if dx ~= 0 then
                  own[k + 1] = gc[k + 1][(dx > 0 and N or 0) + 1]
                  edge[k + 1] = h[k + 1][(dx > 0 and 0 or N) + 1]
                else
                  own[k + 1] = gc[(dy > 0 and N or 0) + 1][k + 1]
                  edge[k + 1] = h[(dy > 0 and 0 or N) + 1][k + 1]
                end
              end
              local emx, emn, omx, below = edge[1], edge[1], own[1], false
              for k = 1, N + 1 do
                if edge[k] > emx then emx = edge[k] end
                if edge[k] < emn then emn = edge[k] end
                if own[k] > omx then omx = own[k] end
                if own[k] < edge[1] - 0.5 then below = true end
              end
              if not (emx - emn > 0.5 or below or omx - edge[1] < 3.5) then
                local g = H.gcopy(gc)
                grids:set(cell, g)
                for k = 0, N do
                  if dx ~= 0 then g[k + 1][(dx > 0 and N or 0) + 1] = edge[1]
                  else g[(dy > 0 and N or 0) + 1][k + 1] = edge[1] end
                end
              end
            end
          end
        end
      end
    end
  end

  -- ── solve (py 3480-3778) ───────────────────────────────────────────────

  function M.solve(layout_id, reference, marks, topology)                    -- e3dsterr1 (+topology)
    return M.finish(M.solve_auto(layout_id, reference, topology), marks)
  end

  -- dict(pieces) with each piece copied (pieces == before compares values)
  function H.pieces_copy(p)
    local d = pyx.odict()
    for k, v in p:items() do d:set(k, { v[1], v[2] }) end
    return d
  end
  function H.pieces_equal(a, b)
    if a:len() ~= b:len() then return false end
    for k, v in b:items() do
      local w = a:get(k)
      if w == nil or w[1] ~= v[1] or w[2] ~= v[2] then return false end
    end
    return true
  end

  -- solve_auto's reference block: kept, keep_shift, kept_cuts
  function H.keep_reference(c, reference, flat, kept, keep_shift, kept_cuts)
    local vrf = S.import("voxel_relief_fixes")
    for cell in c.keep:iter() do
      local src = c.src:get(cell)
      local idx = vrf.layout_index(src[1])
      local t = idx and reference.layouts[idx]
      if t ~= nil then
        local g = t.cells[vrf.ck(src[2], src[3])]
        local grid = {}
        for j = 0, N do
          local row = {}
          for i = 0, N do row[i + 1] = t.base + (g and g[j * (N + 1) + i + 1] or 0) end
          grid[j + 1] = row
        end
        kept:set(cell, grid)
      end
    end
    local function ref_at(cell)
      local src = c.src:get(cell)
      local idx = vrf.layout_index(src[1])
      local t = idx and reference.layouts[idx]
      if t == nil then return nil end
      local g = t.cells[vrf.ck(src[2], src[3])]
      if g then
        local m = g[1]
        for k = 2, #g do if g[k] < m then m = g[k] end end
        return t.base + m
      end
      return t.base
    end
    local seen = {}
    for _, start in ipairs(kept:keys()) do
      if not seen[start] then
        local run, todo = {}, { start }
        seen[start] = true
        while #todo > 0 do
          local cl = table.remove(todo)
          run[#run + 1] = cl
          local x, y = unxy(cl)
          for _, n in ipairs(H.four(x, y)) do
            if kept:has(n) and not seen[n] then
              seen[n] = true
              todo[#todo + 1] = n
            end
          end
        end
        local shifts = pyx.odict()
        for _, cl in ipairs(run) do
          local x, y = unxy(cl)
          for _, n in ipairs(H.four(x, y)) do
            if not (kept:has(n) or not flat:has(n) or c.kind:get(n) ~= GROUND or c:water(n)) then
              local r = ref_at(n)
              if r ~= nil then H.count(shifts, py.round(flat:get(n) - r)) end
            end
          end
        end
        if shifts:len() > 0 then
          local d = H.most_common(shifts)
          if d ~= 0 then
            for _, cl in ipairs(run) do
              kept:set(cl, H.gshift(kept:get(cl), d))
              keep_shift:set(cl, d)
            end
          end
        end
      end
    end
    for cell in kept:items() do
      local src = c.src:get(cell)
      local lay = vrf.layout_index(src[1])
      local rec = lay and reference.cuts[vrf.cutkey(lay, src[2], src[3])]
      if rec ~= nil then
        local o = { rec[1], rec[2] + reference.layouts[lay].base + keep_shift:get(cell, 0) }
        for i = 3, #rec do o[i] = rec[i] end
        kept_cuts:set(cell, o)
      end
    end
  end

  -- solve_auto's "gap in a face" pass (pieces in place; c.cheeks)
  function H.face_gaps(c, pieces)
    local function gap_cell(n, h)
      local q = pieces:get(n)
      if q == nil or q[1] ~= "F" or c.keep:has(n) or c.bridges:has(n) then return false end
      local k = c.kind:get(n)
      if not (k == GROUND or (k == UNKNOWN and (c:role(n) ~= "tree" or c:metatile(n) >= vb.NUM_PRIMARY))) then
        return false
      end
      if q[2] >= h - 0.5 then return k == GROUND end
      local nx, ny = unxy(n)
      local north = pieces:get(xy(nx, ny - 1))
      return abs(q[2] - (h - LEVEL)) < 0.5 and north ~= nil and north[2] >= h - 0.5
        and c.kind:get(xy(nx, ny - 1)) ~= ROCK
    end
    local cells = pieces:keys()
    table.sort(cells, function(a, b)
      local ax, ay = unxy(a)
      local bx, by = unxy(b)
      if ay ~= by then return ay > by end
      return ax < bx
    end)
    for _, cell in ipairs(cells) do
      local x, y = unxy(cell)
      local left = pieces:get(xy(x - 1, y))
      if left ~= nil and left[1] == "S" then
        local h = left[2]
        if gap_cell(cell, h) then
          local run = { cell }
          while true do
            local rx = unxy(run[#run])
            local n = xy(rx + 1, y)
            local q = pieces:get(n)
            if q == nil or #run > 6 then run = nil; break end
            if q[1] == "S" and abs(q[2] - h) < 0.5 then break end
            if not gap_cell(n, h) then run = nil; break end
            run[#run + 1] = n
          end
          if run then
            local all = true
            for _, r in ipairs(run) do
              local cx = unxy(r)
              local s = pieces:get(xy(cx, y + 1))
              if not (s ~= nil and s[2] < h - 0.5) then all = false; break end
            end
            if all then
              for _, r in ipairs(run) do pieces:set(r, { "S", h }) end
              local tmp = pyx.xyset()
              tmp:add(xy(x - 1, y))
              tmp:add(xy(unxy(run[#run]) + 1, y))
              c.cheeks:update(tmp)
            end
          end
        end
      end
    end
  end

  -- solve_auto's waterfalls, shoulders and flanks (pieces in place)
  function H.falls_and_flanks(c, pieces, flat)
    local falls = c.falls:list()
    table.sort(falls)
    for _, cell in ipairs(falls) do
      local x, y = unxy(cell)
      if not c.falls:has(xy(x, y - 1)) then
        local run = { cell }
        while true do
          local _, ry = unxy(run[#run])
          if not c.falls:has(xy(x, ry + 1)) then break end
          run[#run + 1] = xy(x, ry + 1)
        end
        local _, ly = unxy(run[#run])
        local above, below = xy(x, y - 1), xy(x, ly + 1)
        if flat:has(above) and flat:has(below) then
          local top, foot = flat:get(above), flat:get(below)
          if not (abs(top - foot - #run * LEVEL) > 0.5) then
            for k, f in ipairs(run) do pieces:set(f, { "S", top - (k - 1) * LEVEL }) end
            for _, side in ipairs({ -1, 1 }) do
              local beside = {}
              local all = true
              for _, f in ipairs(run) do
                local fx, fy = unxy(f)
                local b = xy(fx + side, fy)
                beside[#beside + 1] = b
                if not (pieces:has(b) and c.kind:get(b) == ROCK and not c.keep:has(b) and not c.band:has(b)) then
                  all = false
                end
              end
              if all then
                for k, b in ipairs(beside) do pieces:set(b, { "S", top - (k - 1) * LEVEL }) end
              end
            end
          end
        end
      end
    end
    -- shoulders
    for _ = 1, 2 do
      local ks, vs = {}, {}
      for k, v in pieces:items() do ks[#ks + 1] = k; vs[#vs + 1] = v end
      for idx, cell in ipairs(ks) do
        local p = vs[idx]
        if c.kind:get(cell) == ROCK and (p[1] == "F" or p[1] == "T") and not c.keep:has(cell) then
          local x, y = unxy(cell)
          local south = pieces:get(xy(x, y + 1))
          for _, n in ipairs({ xy(x - 1, y), xy(x + 1, y) }) do
            local q = pieces:get(n)
            if not (q == nil or (q[1] ~= "F" and q[1] ~= "T") or q[2] <= p[2]) then
              local kn = c.kind:get(n)
              if not ((kn ~= TOP and kn ~= ROCK) or south == nil or south[2] < q[2]) then
                local nx = unxy(n)
                pieces:set(cell, { nx > x and "W" or "E", q[2] })
                break
              end
            end
          end
        end
      end
    end
    -- flanks
    local ks, vs = {}, {}
    for k, v in pieces:items() do ks[#ks + 1] = k; vs[#vs + 1] = v end
    for idx, cell in ipairs(ks) do
      local p = vs[idx]
      if c.kind:get(cell) == ROCK and not c.keep:has(cell) and not c.band:has(cell) then
        local x, y = unxy(cell)
        for _, iok in ipairs({ { xy(x + 1, y), xy(x - 1, y), "W" }, { xy(x - 1, y), xy(x + 1, y), "E" } }) do
          local inner, outer, kind = iok[1], iok[2], iok[3]
          local q = pieces:get(inner)
          if not (q == nil or c.kind:get(inner) ~= ROCK
              or not (q[1] == "S" or q[1] == "W" or q[1] == "E" or H.CORNERS[q[1]]) or q[2] <= p[2]) then
            if not (not flat:has(outer) or c.kind:get(outer) == ROCK) then
              local drop = q[2] - flat:get(outer)
              if abs(drop - LEVEL) < 0.5 then
                pieces:set(cell, { kind, q[2] })
              elseif abs(drop - 2 * LEVEL) < 0.5 then
                pieces:set(cell, { kind .. "2", q[2] })
              end
              break
            end
          end
        end
      end
    end
  end

  -- 3410f93: VOXEL_BRIDGE_SLOPES (a cave's bridge falls between its banks)  -- e3dsterr1
  M.BRIDGE_SLOPES = os.getenv("VOXEL_BRIDGE_SLOPES") ~= "0"                  -- e3dsterr1

  -- the decks of a cave's bridges, each a list of cells in Python's set     -- e3dsterr1
  -- order (flood from each sorted start), over sorted starts
  function H.deck_runs(c)                                                    -- e3dsterr1
    local out, seen = {}, {}
    local starts = {}
    for p in c.cave_decks:iter() do starts[#starts + 1] = p end
    table.sort(starts)
    for _, start in ipairs(starts) do
      if not seen[start] then
        local deck, todo = pyx.xyset(), { start }
        deck:add(start)
        while #todo > 0 do
          local p = todo[#todo]; todo[#todo] = nil
          local x, y = unxy(p)
          for _, n in ipairs({ xy(x + 1, y), xy(x - 1, y), xy(x, y + 1), xy(x, y - 1) }) do
            if c.cave_decks:has(n) and not deck:has(n) then deck:add(n); todo[#todo + 1] = n end
          end
        end
        for p in deck:iter() do seen[p] = true end
        out[#out + 1] = deck
      end
    end
    return out
  end

  function M.solve_auto(layout_id, reference, topology)                      -- e3dsterr1 (+topology)
    if S.v2 and topology == nil then topology = M._topology() end            -- e3dsterr1
    local members = M.group_of(layout_id)
    local c = M.Cells(members)
    local runs = M.runs_of(c)
    local comp = M.terraces(c, runs)
    local ref, meets
    if reference ~= nil then
      ref = M.reference_heights(reference, members)
      meets = M.seam_faces(reference, members, topology)                     -- e3dsterr1
    end
    local level, dropped = M.solve_levels(c, comp, runs, ref, meets)
    if S.v2 and M.BRIDGE_SLOPES and c.cave_decks:len() > 0 then              -- e3dsterr1
      -- each cave bridge tied to the bank at its west / north end alone,
      -- kept so where fewer of the drawing's faces are contradicted
      local function weight(d) local s = 0; for _, e in ipairs(d) do s = s + e[2] end; return s end
      local loose = {}
      for _, deck in ipairs(H.deck_runs(c)) do
        local trial = {}
        for k in pairs(loose) do trial[k] = true end
        for p in deck:iter() do trial[p] = true end
        local comp2 = M.terraces(c, runs, trial)
        local level2, dropped2 = M.solve_levels(c, comp2, runs, ref, meets)
        if weight(dropped2) < weight(dropped) then
          loose = trial
          comp, level, dropped = comp2, level2, dropped2
        end
      end
    end
    local counted = {}
    for _, r in ipairs(runs) do counted[r[2]] = true; counted[r[4]] = true end
    local byt, torder = {}, {}
    for cell, t in comp:items() do
      local k = pyx.key(t)
      local l = byt[k]
      if l == nil then l = {}; byt[k] = l; torder[#torder + 1] = t end
      l[#l + 1] = cell
    end
    for _, t in ipairs(torder) do
      local cells = byt[pyx.key(t)]
      local skip = #cells > 4
      if not skip then
        for _, cell in ipairs(cells) do
          if counted[cell] or c.kind:get(cell) ~= GROUND or c:water(cell) then skip = true; break end
        end
      end
      if not skip then
        local round_it = pyx.odict()
        for _, cell in ipairs(cells) do
          local x, y = unxy(cell)
          for _, n in ipairs(H.four(x, y)) do
            if comp:has(n) and comp:get(n) ~= t and not c:water(n) then
              H.count(round_it, level:get(comp:get(n)))
            end
          end
        end
        if round_it:len() > 0 then
          local best, k = H.most_common(round_it)
          local total = 0
          for _, v in round_it:items() do total = total + v end
          if best ~= level:get(t) and 2 * k > total then level:set(t, best) end
        end
      end
    end
    local U = M.upper_levels(c, comp, level, runs)
    local fixed = pyx.xyset()
    for _, r in ipairs(runs) do
      local d, hi, cells, lo = r[1], r[2], r[3], r[4]
      if comp:has(hi) and comp:has(lo) then
        local _, n = M.steps(c, cells, d)
        if level:get(comp:get(hi)) - level:get(comp:get(lo)) == LEVEL * n then
          for _, cell in ipairs(cells) do fixed:add(cell) end
        end
      end
    end
    local flat = pyx.odict()
    for cell, t in comp:items() do flat:set(cell, level:get(t)) end
    for k, v in M.unknown_levels(c, comp, level, U):items() do flat:set(k, v) end
    U = M.settle(c, U, flat, fixed)
    for _, cell in ipairs(H.keys_sorted(c.band)) do
      local side = c.band:get(cell)
      local x, y = unxy(cell)
      local up = side == "W" and 1 or -1
      local hi = xy(x + up, y)
      if c.band:get(hi) ~= side then
        local chain = { cell }
        while c.band:get(xy(unxy(chain[#chain]) - up, y)) == side do
          chain[#chain + 1] = xy(unxy(chain[#chain]) - up, y)
        end
        local lo = xy(unxy(chain[#chain]) - up, y)
        if not (not flat:has(hi) or not flat:has(lo) or c.kind:get(hi) == ROCK or c.kind:get(lo) == ROCK)
            and not (abs(flat:get(hi) - flat:get(lo) - LEVEL * #chain) > 0.5) then
          for i, b in ipairs(chain) do U:set(b, flat:get(hi) - LEVEL * (i - 1)) end
        end
      end
    end
    local landings = M.ledge_landings(c, flat)
    local kept, keep_shift, kept_cuts = pyx.odict(), pyx.odict(), pyx.odict()
    if reference ~= nil then H.keep_reference(c, reference, flat, kept, keep_shift, kept_cuts) end
    local kept_berm, kept_cuts_berm = kept:copy(), kept_cuts:copy()
    local ledges = M.lay_ledges(c, nil, flat, kept, kept_cuts)
    local pieces = M.blocks(c, U, flat, kept)
    H.face_gaps(c, pieces)
    H.falls_and_flanks(c, pieces, flat)
    local measured = {}
    for _, r in ipairs(runs) do
      if r[1] == "S" then measured[pyx.key({ r[2], r[4] })] = true end
    end
    for _ = 1, 3 do
      local before = H.pieces_copy(pieces)
      M.staircases(c, pieces, flat, kept)
      M.level_bands(c, pieces, flat, kept, measured)
      if H.pieces_equal(pieces, before) then break end
    end
    M.unstand(c, pieces, flat, kept)
    M.face_ends(c, pieces, flat, kept)
    M.hidden_drops(c, pieces, flat, kept)
    M.hidden_face_ends(c, pieces, flat, kept)
    M.rim_backs(c, pieces, flat, kept)
    M.rough_fields(c, pieces, flat, kept, topology and topology[1] or nil)   -- e3dsterr1
    if S.v2 then M.cave_bands(c, pieces, flat) end                           -- e3dsterr1
    if meets ~= nil then M.seam_edges(c, pieces, ref, meets, kept) end
    -- 3410f93 voxel_terrace_learn: off unless VOXEL_TERRACE_LEARN is set or a  -- e3dsterr1
    -- map of the group has "learned" in the fixes file (none at 3410f93):
    -- not ported - refuse rather than read differently
    if S.v2 then H.check_learn(c) end                                        -- e3dsterr1
    return { cells = c, comp = comp, level = level, U = U, flat = flat, kept = kept,
             pieces = pieces, dropped = dropped, keep_shift = keep_shift,
             kept_cuts = kept_cuts, kept_berm = kept_berm, kept_cuts_berm = kept_cuts_berm,
             landings = landings, ledges = ledges,
             drawn = S.v2 and pieces or nil, learned = S.v2 and pyx.odict() or nil }  -- e3dsterr1
  end

  function H.check_learn(c)                                                  -- e3dsterr1
    local mode = os.getenv("VOXEL_TERRACE_LEARN")
    if mode ~= nil and mode:match("%S") and mode:match("^%s*(.-)%s*$") ~= "0" then
      error("voxel_terraces: VOXEL_TERRACE_LEARN is not ported", 0)
    end
    local fixes = S.import("voxel_relief_fixes").load_fixes()
    local layouts = fixes.layouts or {}
    for _, mem in ipairs(c.members) do
      local l = layouts[mem[1]]
      if type(l) == "table" and H.truthy(l.learned) then
        error("voxel_terraces: a \"learned\" map needs voxel_terrace_learn (not ported): " .. mem[1], 0)
      end
    end
  end

  -- 3410f93 slope_decks: a cave bridge between banks at different levels   -- e3dsterr2
  -- falls evenly from one to the other (grids changed in place); -> set
  function M.slope_decks(c, flat, grids)                                     -- e3dsterr2
    local out = pyx.xyset()
    if not M.BRIDGE_SLOPES then return out end
    local done = {}
    local starts = c.cave_decks:list()
    table.sort(starts)
    for _, start in ipairs(starts) do
      if not done[start] then
        local deck, todo = { [start] = true }, { start }
        while #todo > 0 do
          local p = table.remove(todo)
          local x, y = unxy(p)
          for _, n in ipairs({ xy(x + 1, y), xy(x - 1, y), xy(x, y + 1), xy(x, y - 1) }) do
            if c.cave_decks:has(n) and not deck[n] then deck[n] = true; todo[#todo + 1] = n end
          end
        end
        local x0, x1, y0, y1
        for p in pairs(deck) do
          done[p] = true
          local x, y = unxy(p)
          if x0 == nil then x0, x1, y0, y1 = x, x, y, y end
          if x < x0 then x0 = x end
          if x > x1 then x1 = x end
          if y < y0 then y0 = y end
          if y > y1 then y1 = y end
        end
        local wide = x1 - x0 >= y1 - y0
        local dx, dy = 0, 1
        if wide then dx, dy = 1, 0 end
        local firsts = {}
        for p in pairs(deck) do
          local x, y = unxy(p)
          if not deck[xy(x - dx, y - dy)] then firsts[#firsts + 1] = p end
        end
        table.sort(firsts)
        for _, first in ipairs(firsts) do
          local run = { first }
          while true do
            local lx, ly = unxy(run[#run])
            local nx = xy(lx + dx, ly + dy)
            if not deck[nx] then break end
            run[#run + 1] = nx
          end
          local fx, fy = unxy(first)
          local lx, ly = unxy(run[#run])
          local a, b = xy(fx - dx, fy - dy), xy(lx + dx, ly + dy)
          local skip = false
          for _, n in ipairs({ a, b }) do
            if not flat:has(n) or not grids:has(n) or not c:walked(n) or c.bridges:has(n) then skip = true end
          end
          if not skip then
            for _, cell in ipairs(run) do if not grids:has(cell) then skip = true end end
            if not skip and abs(flat:get(a) - flat:get(b)) < 0.5 then skip = true end
          end
          if not skip then
            local fa, fb = flat:get(a), flat:get(b)
            for k0, cell in ipairs(run) do
              local k = k0 - 1
              local at = {}
              for i = 0, N do at[i + 1] = fa + (fb - fa) * (k + i / N) / #run end
              local g = {}
              for j = 1, N + 1 do
                local row = {}
                for i = 1, N + 1 do row[i] = wide and at[i] or at[j] end
                g[j] = row
              end
              grids:set(cell, g)
              out:add(cell)
            end
          end
        end
      end
    end
    return out
  end

  function H.drop(od, k) if od:has(k) then od:del(k) end end                 -- e3dsterr2 (dict.pop(k, None))
  -- art.alias.get(m, m): an odict on an aliased LayoutArt, a plain table   -- e3dsterr2
  -- on gen_voxel_relief_v2's CaveArt
  function H.alias_get(art, m)
    local al = art.alias
    if pyx.is_odict(al) then return al:get(m, m) end
    local v = al[m]
    if v == nil then return m end
    return v
  end
  -- shallow copy of a Cells (Python copy.copy(c))                          -- e3dsterr2
  function H.cells_copy(c)
    local c2 = setmetatable({}, getmetatable(c))
    for k, v in pairs(c) do c2[k] = v end
    return c2
  end
  -- c with the cells of set `drop` no ledges (jumps, keep, ledges)          -- e3dsterr2
  function H.cells_unledge(c, drop)
    c = H.cells_copy(c)
    local jumps = pyx.odict()
    for k, v in c.jumps:items() do if not drop:has(k) then jumps:set(k, v) end end
    c.jumps = jumps
    c.keep, c.ledges = c.keep:diff(drop), c.ledges:diff(drop)
    return c
  end

  -- 3410f93 finish(auto, marks, behind, masks)                              -- e3dsterr2
  function H.finish_v2(auto, marks, behind, masks)
    local c, kept = auto.cells, auto.kept
    local pieces, flat = auto.pieces:copy(), auto.flat:copy()
    if marks == nil then
      local fixes = S.import("voxel_relief_fixes").load_fixes()
      marks = M.load_marks(c, fixes, M.zero_of(auto, fixes))
    end
    -- a ledge marked with a piece of the mountain is that piece, no ledge
    local rock = pyx.xyset()
    for cell, m in marks:items() do
      if c.jumps:has(cell) and m.piece ~= nil and m.piece ~= "auto" then rock:add(cell) end
    end
    if rock:len() > 0 then
      c = H.cells_unledge(c, rock)
      local k2 = pyx.odict()
      for k, v in kept:items() do if not rock:has(k) then k2:set(k, v) end end
      kept = k2
    end
    local marked = M.apply_marks(c, pieces, flat, kept, marks)
    kept = (auto.kept_berm or kept):copy()
    local cuts = (auto.kept_cuts_berm or auto.kept_cuts or pyx.odict()):copy()
    for cell in rock:iter() do H.drop(kept, cell); H.drop(cuts, cell) end
    local ledge_marks = pyx.odict()
    for cell, m in marks:items() do
      if c.jumps:has(cell) then ledge_marks:set(cell, m) end
    end
    -- a cave's ledge on level ground is that ground, no ledge
    if M.LEDGE_FIXES then
      local level = pyx.xyset()
      for cell, ways in M.ledge_sides(c, pieces, flat, ledge_marks):items() do
        if not marks:has(cell) and gr.is_cave(c.src:get(cell)[1]) then
          local all = true
          for _, hl in ways:items() do
            if not (hl[1] ~= false and hl[1] ~= nil and hl[2] ~= false and hl[2] ~= nil
                    and abs(hl[1] - hl[2]) <= 0.5) then all = false; break end
          end
          if all then level:add(cell) end
        end
      end
      if level:len() > 0 then
        c = H.cells_unledge(c, level)
        for cell in level:iter() do H.drop(kept, cell); H.drop(cuts, cell) end
      end
    end
    local ledges = M.lay_ledges(c, pieces, flat, kept, cuts, ledge_marks)
    local soil_marks = pyx.odict()
    for cell, m in marks:items() do
      if c.keep:has(cell) and not c.jumps:has(cell) then soil_marks:set(cell, m) end
    end
    M.lay_soil(c, pieces, kept, cuts, soil_marks, marked)
    local under, below = pyx.odict(), pyx.odict()
    for cell, m in marks:items() do
      if m.under ~= nil and m.under ~= "" then under:set(cell, m.under) end
    end
    for cell, m in marks:items() do
      if m.below ~= nil then below:set(cell, m.below) end
    end
    local t = pyx.xyset():update_dict(ledge_marks)
    t = t:union(pyx.xyset():update_dict(soil_marks))
    t = t:union(pyx.xyset():update_dict(under))
    t = t:union(pyx.xyset():update_dict(below))
    marked:update(t)
    local grids = pyx.odict()
    for cell, p in pieces:items() do grids:set(cell, M.piece_grid(p[1], p[2])) end
    for cell, g in kept:items() do grids:set(cell, g) end
    M.faces_at_landings(c, pieces, grids, ledges.steps, ledges.sides)
    M.slope_decks(c, flat, grids)
    M.behind_trees(c, flat, grids, pieces, marked)
    -- a cave's bridge over the floor walked under it: that floor is the layer under its deck
    local decks = c.cave_decks:list()
    table.sort(decks)
    for _, cell in ipairs(decks) do
      if not (below:has(cell) or under:has(cell) or not grids:has(cell)) then
        local ends = {}
        local cx, cy = unxy(cell)
        for _, dy in ipairs({ -1, 1 }) do
          local ny = cy + dy
          while c.cave_decks:has(xy(cx, ny)) do ny = ny + dy end
          local n = xy(cx, ny)
          if grids:has(n) and flat:has(n) and c:walked(n) and not c.bridges:has(n) then ends[#ends + 1] = n end
        end
        local deck_low = math.huge
        for _, r in ipairs(grids:get(cell)) do for _, v in ipairs(r) do if v < deck_low then deck_low = v end end end
        local low = {}
        for _, n in ipairs(ends) do
          local hi = -math.huge
          for _, r in ipairs(grids:get(n)) do for _, v in ipairs(r) do if v > hi then hi = v end end end
          if hi < deck_low - 0.5 then low[#low + 1] = n end
        end
        if #low > 0 then
          local lv = flat:get(low[1])
          for q = 2, #low do if flat:get(low[q]) < lv then lv = flat:get(low[q]) end end
          below:set(cell, { level = lv, piece = "F" })
        end
      end
    end
    if behind == nil then behind = M.load_behind(c) end
    if masks == nil then masks = M.load_masks() end
    local sol = {}
    for k, v in pairs(auto) do sol[k] = v end
    sol.cells, sol.pieces, sol.flat, sol.grids, sol.marked, sol.kept = c, pieces, flat, grids, marked, kept
    sol.kept_cuts, sol.ledges, sol.under, sol.below = cuts, ledges, under, below
    sol.behind, sol.masks = behind, masks
    return sol
  end

  function M.finish(auto, marks, behind, masks)                              -- e3dsterr2 (+behind, masks)
    if S.v2 then return H.finish_v2(auto, marks, behind, masks) end          -- e3dsterr2
    local c, kept = auto.cells, auto.kept
    local pieces, flat = auto.pieces:copy(), auto.flat:copy()
    if marks == nil then marks = M.load_marks(c, nil, M.zero_of(auto)) end
    local marked = M.apply_marks(c, pieces, flat, kept, marks)
    kept = (auto.kept_berm or kept):copy()
    local cuts = (auto.kept_cuts_berm or auto.kept_cuts or pyx.odict()):copy()
    local ledge_marks, soil_marks, under = pyx.odict(), pyx.odict(), pyx.odict()
    for cell, m in marks:items() do
      if c.jumps:has(cell) then ledge_marks:set(cell, m) end
    end
    local ledges = M.lay_ledges(c, pieces, flat, kept, cuts, ledge_marks)
    for cell, m in marks:items() do
      if c.keep:has(cell) and not c.jumps:has(cell) then soil_marks:set(cell, m) end
    end
    M.lay_soil(c, pieces, kept, cuts, soil_marks, marked)
    for cell, m in marks:items() do
      if H.truthy(m.under) and m.under ~= "" and c.bridges:has(cell) then under:set(cell, m.under) end
    end
    local t = pyx.xyset():update_dict(ledge_marks)
    t = t:union(pyx.xyset():update_dict(soil_marks))
    t = t:union(pyx.xyset():update_dict(under))
    marked:update(t)
    local grids = pyx.odict()
    for cell, p in pieces:items() do grids:set(cell, M.piece_grid(p[1], p[2])) end
    for cell, g in kept:items() do grids:set(cell, g) end
    M.faces_at_landings(c, pieces, grids, ledges.steps)
    M.behind_trees(c, flat, grids, pieces, marked)
    local sol = {}
    for k, v in pairs(auto) do sol[k] = v end
    sol.pieces, sol.flat, sol.grids, sol.marked, sol.kept = pieces, flat, grids, marked, kept
    sol.kept_cuts, sol.ledges, sol.under = cuts, ledges, under
    return sol
  end

  -- ── hand marks (py 3801-3983) ──────────────────────────────────────────

  M.MARK_PIECES = { "F", "S", "W", "E", "W2", "E2", "cSE", "cSW", "vSE", "vSW" }
  H.MARK_PIECES = gr._set_of(M.MARK_PIECES)

  M.UNDER_MARKS = { open = true, rock = true, wall = true }                 -- e3dsterr2

  function M.zero_of(auto, fixes)                                            -- e3dsterr2 (+fixes)
    local c = auto.cells
    local tops = pyx.odict()
    local src = auto.pieces
    if S.v2 and auto.drawn ~= nil then src = auto.drawn end                  -- e3dsterr2
    for cell, p in src:items() do
      if p[1] == "F" and c.kind:get(cell) == GROUND then
        H.count(tops, LEVEL * py.round(p[2] / LEVEL))
      end
    end
    if not S.v2 then return H.most_common(tops) or 0 end
    -- e3dsterr2: moved by a map's "zero" in the fixes file
    local main = H.most_common(tops) or 0
    fixes = fixes or S.import("voxel_relief_fixes").load_fixes()
    local layouts = H.jget(fixes, "layouts")
    local moved = 0
    for _, mem in ipairs(c.members) do
      local z = H.jget(H.jget(layouts, mem[1]), "zero")
      if H.jtruthy(z) then moved = z; break end
    end
    return main + LEVEL * moved
  end

  -- d.get(k) of a decoded json object (None for null)
  function H.jget(obj, k)
    if type(obj) ~= "table" or obj == json.null then return nil end
    local v = obj[k]
    if v == json.null then return nil end
    return v
  end
  -- Python truthiness of a decoded json value
  function H.jtruthy(v)
    if v == nil or v == json.null or v == false then return false end
    if type(v) == "table" then return #json.keys(v) > 0 or #v > 0 end
    if type(v) == "number" then return v ~= 0 end
    if type(v) == "string" then return v ~= "" end
    return true
  end

  function M.load_marks(c, fixes, zero)
    zero = zero or 0
    local vrf = S.import("voxel_relief_fixes")
    fixes = fixes or vrf.load_fixes()
    local out = pyx.odict()
    local layouts = H.jget(fixes, "layouts")
    local TWINS = M.TWINS or H.TWINS
    for _, mem in ipairs(c.members) do
      local lid, ox, oy = mem[1], mem[2], mem[3]
      local own = H.jget(H.jget(layouts, lid), "terraces")
      if not H.jtruthy(own) then
        local tw = TWINS[lid]
        own = tw and H.jget(H.jget(layouts, tw), "terraces") or nil
      end
      if own ~= nil then
        for _, key in ipairs(json.keys(own)) do
          local m = own[key]
          local sx, sy = key:match("^%s*([^,]-)%s*,%s*([^,]-)%s*$")
          local x, y = py.int(tonumber(sx)), py.int(tonumber(sy))
          local level = H.jget(m, "level")
          local piece = H.jget(m, "piece")
          if piece ~= nil and not H.MARK_PIECES[piece:match("^[^:]*")] then
            error(("ValueError: %s %s: no piece %q"):format(lid, key, piece))
          end
          local e = { piece = piece }
          if level ~= nil then e.level = zero + LEVEL * level end
          local foot = H.jget(m, "foot")
          if foot ~= nil then e.foot = zero + LEVEL * foot end
          local under = H.jget(m, "under")
          if S.v2 then                                                       -- e3dsterr2
            if M.UNDER_MARKS[under] then e.under = under end
            local below = H.jget(m, "below")
            if type(below) == "table" and below ~= json.null and H.jget(below, "level") ~= nil then
              local kind = H.jget(below, "piece")
              if not H.jtruthy(kind) then kind = "F" end
              if not H.MARK_PIECES[M.split_kind(kind)[1]] then
                error(("ValueError: %s %s: no piece %q below"):format(lid, key, kind))
              end
              e.below = { level = zero + LEVEL * H.jget(below, "level"), piece = kind }
              local wall = H.jget(below, "wall")
              if wall ~= nil then e.below.wall = py.int(wall) end
            end
          elseif under == "rock" or under == "open" then e.under = under end
          out:set(xy(x + ox, y + oy), e)
        end
      end
    end
    return out
  end

  -- 3410f93 load_behind: pyx.odict xy -> metatile (-1 transparent)        -- e3dsterr2
  function M.load_behind(c, fixes)
    local out = pyx.odict()
    if os.getenv("VOXEL_TERRACE_MARKS") == "0" then return out end
    fixes = fixes or S.import("voxel_relief_fixes").load_fixes()
    local layouts = H.jget(fixes, "layouts")
    local TWINS = M.TWINS or H.TWINS
    for _, mem in ipairs(c.members) do
      local lid, ox, oy = mem[1], mem[2], mem[3]
      local own = H.jget(H.jget(layouts, lid), "behind")
      if not H.jtruthy(own) then
        own = H.jget(H.jget(layouts, TWINS[lid]), "behind")
      end
      if own ~= nil then
        for _, key in ipairs(json.keys(own)) do
          local sx, sy = key:match("^%s*([^,]-)%s*,%s*([^,]-)%s*$")
          local x, y = py.int(tonumber(sx)), py.int(tonumber(sy))
          out:set(xy(x + ox, y + oy), py.int(own[key]))
        end
      end
    end
    return out
  end

  function M.tile_key(tileset, m)                                            -- e3dsterr2
    return ("%s:0x%03x"):format(tileset, m)
  end

  function M.own_tile_key(lid, x, y)                                         -- e3dsterr2
    local art = gr.own_art(lid)
    local m = art:metatile(x, y)
    local ts = art.secondary
    if m < vb.NUM_PRIMARY or not art.has_secondary then ts = art.primary end
    return M.tile_key(ts, m)
  end

  -- 3410f93 load_masks: {tile_key = 16 rows (1-based)}                      -- e3dsterr2
  function M.load_masks(fixes)
    local out = {}
    if os.getenv("VOXEL_TERRACE_MARKS") == "0" then return out end
    fixes = fixes or S.import("voxel_relief_fixes").load_fixes()
    local masks = H.jget(fixes, "masks")
    if not H.jtruthy(masks) then return out end
    local names = json.keys(masks)
    table.sort(names)
    for _, name in ipairs(names) do
      local spec = masks[name]
      local rows = {}
      for _, r in ipairs(H.jget(spec, "rows") or {}) do rows[#rows + 1] = band(py.int(r), 0xFFFF) end
      if #rows ~= 16 then error(("ValueError: mask %q: 16 rows, not %d"):format(name, #rows)) end
      for _, key in ipairs(H.jget(spec, "tiles") or {}) do out[key] = rows end
    end
    return out
  end

  function M.marked_layouts(fixes)
    local vrf = S.import("voxel_relief_fixes")
    fixes = fixes or vrf.load_fixes()
    local layouts = H.jget(fixes, "layouts")
    local ids = {}
    if layouts ~= nil then
      for _, k in ipairs(json.keys(layouts)) do ids[#ids + 1] = k end
    end
    table.sort(ids)
    local marked, is = {}, {}
    for _, lid in ipairs(ids) do
      if H.jtruthy(H.jget(layouts[lid], "terraces")) then
        marked[#marked + 1] = lid
        is[lid] = true
      end
    end
    local extra = {}
    for twin, lid in pairs(M.TWINS or H.TWINS) do
      if is[lid] and not is[twin] then extra[#extra + 1] = twin end
    end
    table.sort(extra)
    for _, t in ipairs(extra) do marked[#marked + 1] = t end
    return marked
  end

  function M._named(kind, drop)
    if abs(drop - LEVEL) < 0.5 then return kind end
    if (kind == "W" or kind == "E") and abs(drop - 2 * LEVEL) < 0.5 then return kind .. "2" end
    return ("%s:%g"):format(kind, py.round(drop, 2))
  end

  H.LOW_KIND = { [12] = "S", [5] = "W", [10] = "E", [13] = "cSW", [14] = "cSE", [4] = "vSW", [8] = "vSE" }

  -- level: a plain table xy -> level
  function M.auto_piece(level, cell)
    local x, y = unxy(cell)
    local t = level[cell]
    local function fall(a, b, cc)
      local m
      for _, n in ipairs({ a, b, cc }) do
        local v = level[n]
        if v ~= nil and (m == nil or v < m) then m = v end
      end
      if m == nil then return 0.0 end
      local d = t - m
      if d > 0.0 then return d end
      return 0.0
    end
    local w, e, s = xy(x - 1, y), xy(x + 1, y), xy(x, y + 1)
    local drops = { fall(w), fall(e), fall(w, s, xy(x - 1, y + 1)), fall(e, s, xy(x + 1, y + 1)) }
    local low, drop = 0, nil
    for k = 1, 4 do
      if drops[k] > 0.5 then
        low = low + lshift(1, k - 1)
        if drop == nil or drops[k] > drop then drop = drops[k] end
      end
    end
    if low == 0 then return { "F", t } end
    local kind = H.LOW_KIND[low]
    if kind == nil then
      if fall(s) <= 0.5 then return { "F", t } end
      kind, drop = "S", fall(s)
    end
    return { M._named(kind, drop), t }
  end

  -- auto: a plain membership table of cells; level: plain xy -> level
  function M._mark_runs(c, auto, level)
    local out = {}
    local function share(run, top, foot, kind)
      local k, d = #run, top - foot
      local each
      if d < k * LEVEL then each = d / k else each = LEVEL end
      for i, cell in ipairs(run) do
        local i0 = i - 1
        local fall
        if i0 < k - 1 then fall = each else fall = d - each * (k - 1) end
        out[cell] = { M._named(kind, fall), top - each * i0 }
        level[cell] = top - each * i0
      end
    end
    local function run_from(cell, step, ok)
      local run = { cell }
      while true do
        local lx, ly = unxy(run[#run])
        local n = xy(lx + step[1], ly + step[2])
        if not auto[n] or not ok(n) or abs(level[n] - level[cell]) > 0.5 then return run end
        run[#run + 1] = n
      end
    end
    local cells = {}
    for cell in pairs(auto) do cells[#cells + 1] = cell end
    local seen = {}
    for _, cell in ipairs(H.sorted_yx({ unpack(cells) })) do
      if not (seen[cell] or c.band:has(cell) or not M.is_face(c, cell)) then
        local x, y = unxy(cell)
        local up = xy(x, y - 1)
        if not (auto[up] and M.is_face(c, up) and abs(level[up] - level[cell]) < 0.5) then
          local run = run_from(cell, { 0, 1 }, function(n) return not c.band:has(n) and M.is_face(c, n) end)
          for _, r in ipairs(run) do seen[r] = true end
          local _, ry = unxy(run[#run])
          local foot = xy(x, ry + 1)
          if #run > 1 and level[foot] ~= nil and level[foot] < level[cell] - 0.5 then
            share(run, level[cell], level[foot], "S")
          end
        end
      end
    end
    table.sort(cells)
    for _, cell in ipairs(cells) do
      local side = c.band:get(cell)
      if not (seen[cell] or side == nil) then
        local down = side == "W" and { -1, 0 } or { 1, 0 }
        local x, y = unxy(cell)
        local hi = xy(x - down[1], y)
        if not (auto[hi] and c.band:get(hi) == side and abs(level[hi] - level[cell]) < 0.5) then
          local run = run_from(cell, down, function(n) return c.band:get(n) == side end)
          for _, r in ipairs(run) do seen[r] = true end
          local rx = unxy(run[#run])
          local foot = xy(rx + down[1], y)
          if #run > 1 and level[foot] ~= nil and level[foot] < level[cell] - 0.5 then
            share(run, level[cell], level[foot], side)
          end
        end
      end
    end
    return out
  end

  H.MEET_SIDE = { ["1,0"] = { "E", "W" }, ["-1,0"] = { "W", "E" }, ["0,1"] = { "S", "N" }, ["0,-1"] = { "N", "S" } }

  function M._meet(pieces, a, b)
    local pa, pb = pieces:get(a), pieces:get(b)
    local ga, gb = M.piece_grid(pa[1], pa[2]), M.piece_grid(pb[1], pb[2])
    local ax, ay = unxy(a)
    local bx, by = unxy(b)
    local dx, dy = bx - ax, by - ay
    if dx ~= 0 and dy ~= 0 then
      return abs(ga[(dy > 0 and N or 0) + 1][(dx > 0 and N or 0) + 1]
        - gb[(dy > 0 and 0 or N) + 1][(dx > 0 and 0 or N) + 1]) < 0.5
    end
    local side = H.MEET_SIDE[dx .. "," .. dy]
    local ea, eb = M.edge(ga, side[1]), M.edge(gb, side[2])
    for k = 1, #ea do
      if not (abs(ea[k] - eb[k]) < 0.5) then return false end
    end
    return true
  end

  function M.apply_marks(c, pieces, flat, kept, marks)
    local mk = pyx.odict()
    for cell, m in marks:items() do
      if pieces:has(cell) and not kept:has(cell) and not c.keep:has(cell) then mk:set(cell, m) end
    end
    marks = mk
    if marks:len() == 0 then return pyx.xyset() end
    local level = {}
    for cell, p in pieces:items() do level[cell] = p[2] end
    for cell, m in marks:items() do
      if m.level ~= nil then level[cell] = m.level end
    end
    local auto = {}
    for cell, m in marks:items() do
      if m.piece == nil or m.piece == "auto" then auto[cell] = true end
    end
    local runs = M._mark_runs(c, auto, level)
    for cell, m in marks:items() do
      local p
      if runs[cell] ~= nil then p = runs[cell]
      elseif auto[cell] then p = M.auto_piece(level, cell)
      else p = { m.piece, level[cell] } end
      if c.bridges:has(cell) then p = { "F", level[cell] } end
      pieces:set(cell, p)
      if p[1] == "F" then flat:set(cell, level[cell]) end
    end
    for _, cell in ipairs(H.keys_sorted(marks)) do
      local x, y = unxy(cell)
      for j = -1, 1 do
        for i = -1, 1 do
          if i ~= 0 or j ~= 0 then
            local n = xy(x + i, y + j)
            if not (marks:has(n) or not pieces:has(n) or kept:has(n) or c.keep:has(n) or M._meet(pieces, cell, n))
                and not c:water(n)
                and not (S.v2 and (c.bridges:has(n) or (c.rails and c.rails:has(n)))) then  -- e3dsterr2
              local p = M.auto_piece(level, n)
              pieces:set(n, p)
              if p[1] == "F" then flat:set(n, level[n]) end
            end
          end
        end
      end
    end
    return pyx.xyset():update_dict(marks)
  end

  -- ── into relief.bin (py 3988-4726) ─────────────────────────────────────

  M.CUT_LIFT = 2
  M.FACES = { 0x07c, 0x0a9, 0x079, 0x091 }
  M.BLOCK_WALLS = 4
  M.PLAIN = 1
  M.THIN_DECK = 8
  M.OUTLINE_GREY = { [0x83838b] = true }
  M.GOES_ON = gr.GOES_ON
  M.GOES_ON_FACE = 32
  M.GOES_ON_SOUTH = 64
  M.FACE_TOP = 16
  M.CANOPY = 128
  M.CANOPY_TOP = 0x00E
  M.SIDE_FACE = { W = 0x070, E = 0x072 }
  local GREY = 0x83838b

  -- [k] (0-based 256) = false or {rgb, upper?}
  function M._raw_pixels(art, m)
    local out = {}
    for k = 0, 255 do out[k] = false end
    for layer = 0, 1 do
      local blocks = art:subtiles(m, layer)
      for q0 = 1, #blocks do
        local q = q0 - 1
        local blk = blocks[q0]
        local rgb, idx = blk.rgb, blk.idx
        for j = 0, 7 do
          for i = 0, 7 do
            if idx[j * 8 + i] ~= 0 then
              out[(floor(q / 2) * 8 + j) * 16 + (q % 2) * 8 + i] = { rgb[j * 8 + i], layer == 1 }
            end
          end
        end
      end
    end
    return out
  end

  function M.canopy_mask(art, m)
    local known = rawget(art, "_canopy")
    if known == nil then known = {}; art._canopy = known end
    local hit = known[m]
    if hit == nil then
      local ref = M._raw_pixels(art, M.CANOPY_TOP)
      local crown = {}
      for k = 0, 255 do if ref[k] and ref[k][2] then crown[#crown + 1] = k end end
      local own = M._raw_pixels(art, m)
      local same = {}
      for _, k in ipairs(crown) do
        if own[k] and own[k][1] == ref[k][1] then same[#same + 1] = k end
      end
      hit = false
      if m ~= M.CANOPY_TOP and #same >= 0.9 * #crown then
        local rows = {}
        for j = 1, 16 do rows[j] = 0 end
        for _, k in ipairs(same) do
          rows[floor(k / 16) + 1] = bor(rows[floor(k / 16) + 1], lshift(1, k % 16))
        end
        for k = 0, 255 do
          if not own[k] then rows[floor(k / 16) + 1] = bor(rows[floor(k / 16) + 1], lshift(1, k % 16)) end
        end
        hit = rows
      end
      known[m] = hit
    end
    return hit or nil
  end

  function M.runs_south(art, m)
    local known = rawget(art, "_runs_south")
    if known == nil then known = {}; art._runs_south = known end
    local hit = known[m]
    if hit == nil then
      local img = art:cell_image(m)
      local same = 0
      for j = 0, 15 do
        for i = 0, 15 do
          if img:getrgb(i, j) == img:getrgb(i, 0) then same = same + 1 end
        end
      end
      hit = same >= 192
      known[m] = hit
    end
    return hit
  end

  function M.tree_ground(c, cell)
    local src = c.src:get(cell)
    local lid, x, y = src[1], src[2], src[3]
    local art, m = c.arts[lid], c:metatile(cell)
    local px = {}
    if M.tree_card(c, cell) then
      px = gr._rgb_data(art:cell_image(m, { 0 }))
    else
      local img = gr._rgb_data(art:cell_image(m))
      local rows = M.canopy_mask(art, m) or H.ZERO16
      for k = 0, 255 do
        if band(rshift(rows[floor(k / 16) + 1], k % 16), 1) == 0 then px[#px + 1] = img[k + 1] end
      end
    end
    local drawn, px2 = {}, {}
    for _, p in ipairs(px) do if p ~= GREY then drawn[#drawn + 1] = p end end
    for _, p in ipairs(drawn) do if not gr.ROCK_ALL[p] then px2[#px2 + 1] = p end end
    if #px2 < 8 then
      if M.tree_card(c, cell) or #drawn < 8 then return nil end
      return gr.plain_ground(art, c.roles_of[lid], {}, x, y, nil, pyx.commonest_rgb(drawn))
    end
    return gr.plain_ground(art, c.roles_of[lid], H.rock_of(c, lid), x, y, nil, pyx.commonest_rgb(px2))
  end

  H.FCOUNT = setmetatable({}, { __mode = "k" })
  function H.fcount(cls)
    local n = H.FCOUNT[cls]
    if n == nil then
      n = 0
      for j = 1, 16 do
        local r = cls[j]
        for i = 1, 16 do if r[i] == "F" then n = n + 1 end end
      end
      H.FCOUNT[cls] = n
    end
    return n
  end

  function M.side_face(c, cell, side)
    local src = c.src:get(cell)
    local lid, x, y = src[1], src[2], src[3]
    local art = c.arts[lid]
    local tiles = side == "W" and H.BAND_WEST or H.BAND_EAST
    local bd, bm
    for n, s in c.band:items() do
      if s == side then
        local ns = c.src:get(n)
        if ns[1] == lid then
          local m = c:metatile(n)
          local tw = M.twin(art, m)
          if tiles[tw] and not H.HEADS[tw] and H.fcount(M.pixel_classes(art, m)) >= 0.5 * 256 then
            local d = abs(ns[2] - x) + abs(ns[3] - y)
            if bd == nil or d < bd then bd, bm = d, m end
          end
        end
      end
    end
    if bd ~= nil then return bm end
    return M.SIDE_FACE[side]
  end

  M.HEAD_DRAWN = { W = 0x068, E = 0x06a }
  M._HEAD_OF = {}

  function M.head_of(art, m)
    m = M.twin(art, m)
    if m >= 0x200 or H.BOULDER_HEAD[m] then return nil end
    local key = tostring(art.primary) .. "|" .. tostring(art.secondary) .. "|" .. m .. "|" .. gr.reading_key(art)
    local hit = M._HEAD_OF[key]
    if hit == nil then
      local function face(t)
        local cls = M.pixel_classes(art, t)
        local s, n = {}, 0
        for j = 0, 15 do
          for i = 0, 15 do
            if cls[j + 1][i + 1] == "F" then s[j * 16 + i] = true; n = n + 1 end
          end
        end
        return s, n
      end
      local mine, nm = face(m)
      hit = false
      if nm >= 32 then
        for _, h in ipairs({ M.HEAD_DRAWN.W, M.HEAD_DRAWN.E }) do
          local fh = face(h)
          local diff = 0
          for k in pairs(fh) do if not mine[k] then diff = diff + 1 end end
          for k in pairs(mine) do if not fh[k] then diff = diff + 1 end end
          if diff <= 4 then hit = h; break end
        end
      end
      M._HEAD_OF[key] = hit
    end
    return hit or nil
  end

  function M.head_mask(h)
    local west = h == M.HEAD_DRAWN.W
    local rows = {}
    for j = 0, 15 do
      local v = 0
      for i = 0, 15 do
        local on
        if west then on = i + j <= 15 else on = i >= j end
        if on then v = v + lshift(1, i) end
      end
      rows[j + 1] = v
    end
    return rows
  end

  -- the grey outline pixels of a tile (j * 16 + i), cached per art
  function H.greys(art, m)
    local known = rawget(art, "_tc_grey")
    if known == nil then known = {}; art._tc_grey = known end
    local hit = known[m]
    if hit == nil then
      hit = {}
      local img = art:cell_image(m)
      for j = 0, 15 do
        for i = 0, 15 do
          if img:getrgb(i, j) == GREY then hit[j * 16 + i] = true end
        end
      end
      known[m] = hit
    end
    return hit
  end

  function M.outline(art, m, mask, open_sides)
    local grey = H.greys(art, m)
    if next(grey) == nil then return nil end
    local oW, oE, oN, oS = false, false, false, false
    for _, s in ipairs(open_sides) do
      if s == "W" then oW = true elseif s == "E" then oE = true
      elseif s == "N" then oN = true elseif s == "S" then oS = true end
    end
    local todo = {}
    for p in pairs(grey) do
      local i, j = p % 16, floor(p / 16)
      local go = (oW and i == 0) or (oE and i == 15) or (oN and j == 0) or (oS and j == 15)
      if not go and mask then
        for _, ab in ipairs({ { i - 1, j }, { i + 1, j }, { i, j - 1 }, { i, j + 1 } }) do
          local a, b = ab[1], ab[2]
          if a >= 0 and a < 16 and b >= 0 and b < 16 and band(rshift(mask[b + 1], a), 1) ~= 0 then
            go = true
            break
          end
        end
      end
      if go then todo[#todo + 1] = p end
    end
    local seen, any = {}, false
    while #todo > 0 do
      local p = table.remove(todo)
      if not seen[p] then
        seen[p] = true
        any = true
        local i, j = p % 16, floor(p / 16)
        for _, ab in ipairs({ { i - 1, j }, { i + 1, j }, { i, j - 1 }, { i, j + 1 } }) do
          local a, b = ab[1], ab[2]
          if a >= 0 and a < 16 and b >= 0 and b < 16 then
            local q = b * 16 + a
            if grey[q] and not seen[q] then todo[#todo + 1] = q end
          end
        end
      end
    end
    if not any then return nil end
    local rows = {}
    for j = 0, 15 do
      local v = 0
      for i = 0, 15 do if seen[j * 16 + i] then v = v + lshift(1, i) end end
      rows[j + 1] = v
    end
    return rows
  end

  function M.edge(grid, side)
    if side == "N" then return grid[1] end
    if side == "S" then return grid[N + 1] end
    local col = side == "W" and 1 or N + 1
    local out = {}
    for j = 1, N + 1 do out[j] = grid[j][col] end
    return out
  end

  -- any(p - q > 0.5 for p, q in zip(edge(a, sa), edge(b, sb)))
  function H.over(a, sa, b, sb)
    local ea, eb = M.edge(a, sa), M.edge(b, sb)
    for k = 1, N + 1 do
      if ea[k] - eb[k] > 0.5 then return true end
    end
    return false
  end

  function M._sample(g, px, pyy)
    local fx, fy = px / 4.0, pyy / 4.0
    local a, b = math.min(py.int(fx), N - 1), math.min(py.int(fy), N - 1)
    local tx, ty = fx - a, fy - b
    return ((g[b + 1][a + 1] * (1 - tx) + g[b + 1][a + 2] * tx) * (1 - ty)
      + (g[b + 2][a + 1] * (1 - tx) + g[b + 2][a + 2] * tx) * ty)
  end

  -- 3410f93 plain_top: the plainest top a map draws (cached on the cells)   -- e3dsterr2
  function M.plain_top(c, lid)
    local known = rawget(c, "_plain_top")
    if known == nil then known = {}; c._plain_top = known end
    local hit = known[lid]
    if hit == nil then
      local art = c.arts[lid]
      local bs, bm
      for cell, k in c.kind:items() do
        if k == TOP and c.src:get(cell)[1] == lid and not c.rim:has(cell) then
          local m = c:metatile(cell)
          if not M.ON_TOP[m] then
            local score = 0
            for _, p in ipairs(gr._rgb_data(art:cell_image(m))) do
              if gr.ROCK_TOP[p] then score = score + 1 end
            end
            -- (score, -m) > best
            if bs == nil or score > bs or (score == bs and -m > -bm) then bs, bm = score, m end
          end
        end
      end
      hit = (bs ~= nil and bs >= 192) and bm or false
      known[lid] = hit
    end
    return hit or nil
  end

  function M.behind(c, out, cell, lid, grids, level)
    local x, y = unxy(cell)
    for k = 1, 3 do
      local n = xy(x, y - k)
      local ns = c.src:get(n)
      if ns == nil or ns[1] ~= lid then break end
      repeat
        if grids ~= nil and level ~= nil and grids:has(n) then
          local e = M.edge(grids:get(n), "S")
          local m = e[1]
          for q = 2, #e do if e[q] < m then m = e[q] end end
          if m > level + LEVEL / 2 then
            local r = out:get(n)
            if r ~= nil and r[3] ~= false then return r[3] end
            break           -- (continue)
          end
        end
        local kn = c.kind:get(n)
        if k == 1 and kn == ROCK then return c:metatile(n) end
        if (kn == UNKNOWN and c:role(n) == "tree") or c:crown(n) then
          local m = M.tree_ground(c, n)
          if m ~= nil then return m end
        end
        if kn == GROUND and c:water(n) and M.runs_south(c:art(n), c:metatile(n)) then
          return c:metatile(n)
        end
        if kn == GROUND or kn == TOP then
          local nx, ny = ns[2], ns[3]
          local plain_of = c._plain_of
          if plain_of == nil then plain_of = {}; c._plain_of = plain_of end
          local key = lid .. "|" .. nx .. "|" .. ny
          local m = plain_of[key]
          if m == nil then
            local art = c.arts[lid]
            local seen = art
            if art.own_metatile ~= nil then seen = gr.own_art(lid) end
            local past = H.rock_of(c, lid)
            if seen ~= art then
              local rims = {}
              for r in c.rim:iter() do
                local rs = c.src:get(r)
                if rs[1] == lid then rims[xy(rs[2], rs[3])] = true end
              end
              past = H.union(past, rims)
            end
            local g = gr.plain_ground(seen, c.roles_of[lid], past, nx, ny, "S", nil, seen ~= art)
            if seen ~= art and g ~= nil then g = H.alias_get(art, g) end     -- e3dsterr2 (CaveArt: plain table)
            if g == nil then m = false else m = g end
            plain_of[key] = m
          end
          if S.v2 and kn == TOP and m ~= false and M.ON_TOP[m] and not M.ON_TOP[c:metatile(n)] then  -- e3dsterr2
            -- a top's plainest drawing off the mountain is a boulder's upper half: its plain top instead
            local pt = M.plain_top(c, lid)
            if pt ~= nil then return pt end
          end
          if m == false then return c:metatile(n) end
          return m
        end
        local r = out:get(n)
        if r ~= nil and r[3] ~= false then return r[3] end
      until true
    end
    return 0x071
  end

  function M.low_side(c, cell)
    local side = c.band:get(cell)
    if side == nil then return nil end
    local cls = M.pixel_classes(c:art(cell), c:metatile(cell))
    local rows, js = {}, {}
    for j = 0, 15 do
      local e
      for i = 0, 15 do
        if cls[j + 1][i + 1] == "F" then
          if side == "E" then e = i elseif e == nil then e = i end
        end
      end
      if e ~= nil then rows[j] = e; js[#js + 1] = j end
    end
    if #js < 3 then return nil end
    local n = #js
    local sj0, sx0 = 0, 0
    for _, j in ipairs(js) do sj0 = sj0 + j; sx0 = sx0 + rows[j] end
    local mj, mx = sj0 / n, sx0 / n
    local sq, pr = {}, {}
    for k, j in ipairs(js) do
      sq[k] = py.pow(j - mj, 2)
      pr[k] = (j - mj) * (rows[j] - mx)
    end
    local sj = py.sum(sq)
    if sj == 0 then sj = 1.0 end
    local slope = py.sum(pr) / sj
    local out = {}
    for j = 0, 15 do
      local e = rows[j]
      if e == nil then e = mx + slope * (j - mj) end
      local bits = 0
      for i = 0, 15 do
        local beyond
        if side == "E" then beyond = i > e + 0.5 else beyond = i < e - 0.5 end
        if beyond and cls[j + 1][i + 1] == "T" then bits = bor(bits, lshift(1, i)) end
      end
      out[j + 1] = bits
    end
    return out
  end

  -- how many of a tile's pixels in column i are rock-coloured (per art)
  function H.rock_column(art, m, i)
    local known = rawget(art, "_tc_rockcol")
    if known == nil then known = {}; art._tc_rockcol = known end
    local k = m * 16 + i
    local hit = known[k]
    if hit == nil then
      local img = art:cell_image(m)
      hit = 0
      for j = 0, 15 do if gr.ROCK_ALL[img:getrgb(i, j)] then hit = hit + 1 end end
      known[k] = hit
    end
    return hit
  end

  function M.face_goes_on(c, n, side)
    if not c.src:has(n) or c.kind:get(n) ~= GROUND or not c:water(n) then return false end
    return H.rock_column(c:art(n), c:metatile(n), side == "W" and 15 or 0) >= 12
  end

  function M.edge_strip(mask)
    local any, j0, j15, i0, i15 = false, true, true, true, true
    for j = 0, 15 do
      for i = 0, 15 do
        if band(rshift(mask[j + 1], i), 1) ~= 0 then
          any = true
          if j ~= 0 then j0 = false end
          if j ~= 15 then j15 = false end
          if i ~= 0 then i0 = false end
          if i ~= 15 then i15 = false end
        end
      end
    end
    if any and (j0 or j15 or i0 or i15) then
      return { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
    end
    local out = {}
    for j = 1, 16 do out[j] = mask[j] end
    return out
  end

  M.SPAN = 10                                                                -- e3dsterr2
  M.LIP_ROWS = 6                                                             -- e3dsterr2

  -- 3410f93 lip_mask: rows (1-based) of bits north of a rim's lip, or nil   -- e3dsterr2
  function M.lip_mask(art, m)
    local img = art:cell_image(m)
    local rows = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 }
    local bits = 0
    for i = 0, 15 do
      local j = 0
      for jj = 0, M.LIP_ROWS - 1 do
        if gr.ROCK_RIM[img:getrgb(i, jj)] then j = jj; break end
      end
      for k = 0, j - 1 do rows[k + 1] = bor(rows[k + 1], lshift(1, i)); bits = bits + 1 end
    end
    if bits >= 4 then return rows end
    return nil
  end

  -- 3410f93 wall_from: the quarter of metatile m its wall starts at         -- e3dsterr2
  -- (water: a set table rgb -> true)
  function M.wall_from(art, m, water)
    local px = gr._rgb_data(art:cell_image(m))
    local function rows_set(r0, r1)       -- union of rows r0..r1-1 (0-based)
      local s = {}
      for r = r0, r1 - 1 do
        for i = 1, 16 do s[px[16 * r + i]] = true end
      end
      return s
    end
    local function subset(a, b)
      for k in pairs(a) do if not b[k] then return false end end
      return true
    end
    local wall = rows_set(12, 16)
    if subset(wall, water) then return 3 end
    local k = 3
    while k > 0 and subset(rows_set(4 * (k - 1), 4 * k), wall) do k = k - 1 end
    return k
  end

  function M.drawn_rock_pixels(art, m)
    local known = rawget(art, "_tc_rockpx")
    if known == nil then known = {}; art._tc_rockpx = known end
    local hit = known[m]
    if hit == nil then
      local img = art:cell_image(m)
      hit = 0
      for j = 0, 15 do
        for i = 0, 15 do if gr.ROCK_ALL[img:getrgb(i, j)] then hit = hit + 1 end end
      end
      known[m] = hit
    end
    return hit
  end

  function H.anybits(rows)
    if not rows then return false end
    for j = 1, #rows do if rows[j] ~= 0 then return true end end
    return false
  end
  function H.newrec() return { false, 0, false, false, 0, 0 } end

  -- records' first pass: one cell's record (nil if none)
  function H.record_cell(c, sol, cell, out, ctx)
    local grids, pieces = sol.grids, sol.pieces
    local x, y = unxy(cell)
    local g = grids:get(cell)
    local src = c.src:get(cell)
    local lid, lx, ly = src[1], src[2], src[3]
    local art, roles = c.arts[lid], c.roles_of[lid]
    local kind = c.kind:get(cell)
    local rockish = kind == ROCK or kind == TOP
    local rec = H.newrec()
    for _, w in ipairs({ { xy(x - 1, y), "W", "E" }, { xy(x + 1, y), "E", "W" }, { xy(x, y + 1), "S", "N" } }) do
      local n = w[1]
      if grids:has(n) and H.over(g, w[2], grids:get(n), w[3]) then
        if c.bridges:has(cell) then rec[4] = c:metatile(cell) else rec[4] = ctx.face_of[lid] end
        rec[5] = 0xFF
        rec[6] = bor(rec[6], M.BLOCK_WALLS)
      end
    end
    local mask
    if (rockish or ctx.drawn_rock[cell] ~= nil) and not c:is_stair(cell) and not c:muddy(cell)
        and not c.cheeks:has(cell) and not c.rough:has(cell) then
      local near_rough = false
      for _, n in ipairs(c:_four(cell)) do
        if c.rough:has(n) then near_rough = true; break end
      end
      if not near_rough then mask = gr._cut_mask(art, roles, lx, ly, ctx.local_rock[lid] or {}) end
    end
    local aliased = art.own_metatile ~= nil
    if mask and aliased then
      local m = c:metatile(cell)
      local head = M.twin(art, m)
      if head ~= m and H.HEADS[head] then
        local west = H.HEADS[head] == "W"
        mask = {}
        for j = 0, 15 do
          local v = 0
          for i = 0, 15 do
            local on
            if west then on = i + j <= 15 else on = i >= j end
            if on then v = v + lshift(1, i) end
          end
          mask[j + 1] = v
        end
      end
    end
    if mask and c.src:has(xy(x, y + 1)) and c:role(xy(x, y + 1)) == "tree" and M.is_face(c, cell) then
      mask = nil
    end
    if mask and rockish and not c:is_stair(cell) and not c:muddy(cell) and not c.cheeks:has(cell) then
      local p = pieces:get(cell)
      if p ~= nil and H.BANDS_CORNERS[p[1]] then
        local open_sides = {}
        for _, dn in ipairs({ { "N", xy(x, y - 1) }, { "S", xy(x, y + 1) }, { "W", xy(x - 1, y) }, { "E", xy(x + 1, y) } }) do
          local n = dn[2]
          local ns = c.src:get(n)
          if ns ~= nil and ns[1] == lid then
            local kn = c.kind:get(n)
            if kn ~= ROCK and kn ~= TOP and c:role(n) ~= "tree" then open_sides[#open_sides + 1] = dn[1] end
          end
        end
        local grey = M.outline(art, c:metatile(cell), mask, open_sides)
        if grey ~= nil and H.anybits(grey) then
          local nm = {}
          for j = 1, 16 do nm[j] = band(mask[j], bnot(grey[j])) end
          mask = nm
          if not H.anybits(mask) then mask = nil end
        end
      end
    end
    local low = M.low_side(c, cell)
    local head
    if rockish then head = M.head_of(art, c:metatile(cell)) end
    if head ~= nil and (H.anybits(mask) or H.anybits(low)) then
      mask, low = M.head_mask(head), nil
    end
    local side = c.band:get(cell)
    local foot
    if head ~= nil and mask ~= nil then foot = H.gmin(g) end
    if low and side and c.band:get(side == "W" and xy(x - 1, y) or xy(x + 1, y)) == side then
      low = nil
    elseif low and side and M.face_goes_on(c, side == "W" and xy(x - 1, y) or xy(x + 1, y), side) then
      low = nil
    end
    if low and H.anybits(low) then
      local base = mask or H.ZERO16
      local nm = {}
      for j = 1, 16 do nm[j] = bor(base[j], low[j]) end
      mask = nm
      foot = H.gmin(g)
    end
    if mask and H.anybits(mask) then
      local grounds = {}
      for _, n in ipairs({ xy(x, y - 1), xy(x - 1, y), xy(x + 1, y), xy(x, y + 1) }) do
        if sol.flat:has(n) then
          local kn = c.kind:get(n)
          if kn == GROUND or kn == UNKNOWN then grounds[#grounds + 1] = sol.flat:get(n) end
        end
      end
      if ctx.drawn_rock[cell] ~= nil then
        foot = ctx.drawn_rock[cell]
      elseif foot == nil then
        if #grounds > 0 then
          foot = grounds[1]
          for k = 2, #grounds do if grounds[k] < foot then foot = grounds[k] end end
        else
          foot = H.gmin(g)
        end
      elseif #grounds > 0 then
        for k = 1, #grounds do if grounds[k] < foot then foot = grounds[k] end end
      end
      local lifted = 0
      for j = 0, 15 do
        local row = mask[j + 1]
        if row ~= 0 then
          for i = 0, 15 do
            if band(rshift(row, i), 1) ~= 0 and M._sample(g, i + 0.5, j + 0.5) - foot > M.CUT_LIFT then
              lifted = lifted + 1
            end
          end
        end
      end
      if lifted >= 4 then
        local drawn = mask
        mask = M.edge_strip(mask)
        rec[1], rec[2] = mask, foot
        local seen = art
        if aliased then seen = gr.own_art(lid) end
        local past, content
        if seen ~= art then
          past = ctx.past_alias[lid]
          content = past
        else
          past = ctx.past_plain[lid]
          content = ctx.content_plain[lid]
        end
        local ground = gr._behind(seen, roles, lx, ly, past, drawn, seen ~= art, content, M.OUTLINE_GREY)
        if ground ~= nil and gr._plain_background(seen, seen:metatile(lx, ly), drawn, ground) then
          rec[6] = bor(rec[6], M.PLAIN)
        end
        if seen ~= art and ground ~= nil then ground = art.alias:get(ground, ground) end
        if ground == nil then rec[3] = false else rec[3] = ground end
        if rec[4] ~= false then
          local bits = 0
          for k = 0, 3 do
            for j = 4 * k, 4 * k + 3 do
              if band(mask[j + 1], 1) == 0 then bits = bor(bits, lshift(1, k)) end
              if band(rshift(mask[j + 1], 15), 1) == 0 then bits = bor(bits, lshift(1, 4 + k)) end
            end
          end
          rec[5] = bits
          rec[6] = band(rec[6], bnot(M.BLOCK_WALLS))
        end
      end
    end
    -- its back over lower ground: that ground runs on under it
    local nn = xy(x, y - 1)
    if rec[1] == false and grids:has(nn) then
      local gn = grids:get(nn)
      local north = M.edge(gn, "S")
      if H.over(g, "N", gn, "S") then
        rec[1] = "fill"
        local mn = north[1]
        for k = 2, #north do if north[k] < mn then mn = north[k] end end
        rec[2] = mn
        rec[3] = M.behind(c, out, cell, lid, grids, rec[2])
        local pn = pieces:get(nn)
        local piece = pn and pn[1] or ""
        local side2 = c.band:get(nn)
        if side2 == nil and H.BANDS[piece] then side2 = piece:sub(1, 1) end
        if side2 and c.src:get(nn)[1] == lid then
          local ok = true
          local eN = M.edge(g, "N")
          for k = 1, N + 1 do if not (north[k] <= eN[k] + 0.5) then ok = false; break end end
          if ok then
            for j = 1, N + 1 do
              for i = 1, N + 1 do
                if not (abs(gn[j][i] - gn[N + 1][i]) <= 1.0) then ok = false; break end
              end
              if not ok then break end
            end
          end
          if ok then
            rec[6] = bor(rec[6], M.GOES_ON)
            local on = out:get(nn)
            if on ~= nil and type(on[1]) == "table" and rec[4] == false then
              rec[4] = M.side_face(c, nn, side2)
              rec[6] = bor(rec[6], M.GOES_ON_FACE)
            elseif on ~= nil and band(on[6], M.FACE_TOP) ~= 0 and on[4] ~= false and rec[4] == false then
              rec[4] = on[4]
              rec[6] = bor(rec[6], M.GOES_ON_FACE)
            end
          end
        end
      end
    end
    local under = sol.under and sol.under:get(cell)
    local south = xy(x, y + 1)
    while c.bridges:has(south) do
      local sx, sy = unxy(south)
      south = xy(sx, sy + 1)
    end
    local ks = c.kind:get(south)
    local over_rock = (ks == ROCK or ks == TOP) and grids:has(south)
      and H.gmin(g) - H.gmin(grids:get(south)) >= LEVEL - 0.5
    local bridge = c.bridges:has(cell)
    local band_under = 0
    if bridge and under == nil and over_rock then
      for _, nf in ipairs({ { xy(x, y - 1), M.GOES_ON }, { xy(x, y + 1), M.GOES_ON_SOUTH } }) do
        local n = nf[1]
        local p = pieces:get(n)
        if not c.bridges:has(n) and grids:has(n) and p ~= nil and H.BANDS[p[1]] then
          band_under = nf[2]
          break
        end
      end
    end
    if band_under ~= 0 then
      local from = band_under == M.GOES_ON and xy(x, y - 1) or xy(x, y + 1)
      rec[1], rec[2], rec[3] = "fill", H.gmin(grids:get(from)), false
      rec[4] = c:metatile(cell)
      rec[5] = 0xFF
      rec[6] = bor(band(rec[6], bnot(M.BLOCK_WALLS)), band_under, M.THIN_DECK)
    elseif bridge and (under == "rock" or (under ~= "open" and over_rock)) then
      rec[4] = ctx.face_of[lid]
      rec[5] = 0xFF
      rec[6] = bor(rec[6], M.BLOCK_WALLS)
    elseif bridge then
      local unders = {}
      for _, w in ipairs({ { xy(x - 1, y), "W", "E" }, { xy(x + 1, y), "E", "W" }, { xy(x, y + 1), "S", "N" } }) do
        local n = w[1]
        if grids:has(n) and H.over(g, w[2], grids:get(n), w[3]) then unders[#unders + 1] = n end
      end
      local thin = rec[4] ~= false
      if thin then
        for _, n in ipairs(unders) do
          if not (c:water(n) or c.bridges:has(n)) then thin = false; break end
        end
      end
      if thin then rec[6] = bor(rec[6], M.THIN_DECK) end
      local lows = {}
      for _, n in ipairs({ xy(x, y + 1), xy(x - 1, y), xy(x + 1, y), xy(x, y - 1) }) do
        if grids:has(n) and not c.bridges:has(n) and c:water(n) then lows[#lows + 1] = n end
      end
      if #lows > 0 then
        local bn, bottom
        for _, n in ipairs(lows) do
          local v = H.gmin(grids:get(n))
          if bottom == nil or v < bottom then bn, bottom = n, v end
        end
        if thin and rec[1] == false and bottom < H.gmin(g) - 0.5 then
          rec[1], rec[2], rec[3] = "fill", bottom, c:metatile(bn)
        end
      end
    end
    if rec[4] == false and (c:role(cell) == "tree" or c:crown(cell)) and H.gmax(g) - H.gmin(g) == LEVEL then
      local p = pieces:get(cell)
      local pk = p and p[1] or ""
      if H.BANDS[pk] then rec[4] = M.side_face(c, cell, pk:sub(1, 1)) else rec[4] = ctx.face_of[lid] end
      rec[6] = bor(rec[6], M.FACE_TOP)
    end
    if rec[1] ~= false or rec[4] ~= false then return rec end
    return nil
  end

  -- 3410f93 records' first pass: one cell's record (nil if none)           -- e3dsterr2
  -- (v: hand, lower, decks, planks, built, level_of, drawn_wall, wall_south,
  -- water_colours, has_masks, hand_masks - records_v2's closures)
  function H.record_cell_v2(c, sol, cell, out, ctx, v)
    local grids, pieces = sol.grids, sol.pieces
    local hand, lower, decks = v.hand, v.lower, v.decks
    local built, level_of, wall_south = v.built, v.level_of, v.wall_south
    local x, y = unxy(cell)
    local g = grids:get(cell)
    local src = c.src:get(cell)
    local lid, lx, ly = src[1], src[2], src[3]
    local art, roles = c.arts[lid], c.roles_of[lid]
    local kind = c.kind:get(cell)
    local rockish = kind == ROCK or kind == TOP
    local face_of = ctx.face_of
    local function piece_of(n)
      local p = pieces:get(n)
      return p and p[1] or ""
    end
    local rec = H.newrec()
    -- cliff walls: an edge standing over its neighbour's
    for _, w in ipairs({ { xy(x - 1, y), "W", "E" }, { xy(x + 1, y), "E", "W" }, { xy(x, y + 1), "S", "N" } }) do
      local n = w[1]
      if grids:has(n) then
        local gn = grids:get(n)
        if lower:has(n) and c.cave_decks:has(n) and not c.cave_decks:has(cell) then
          local lw = lower:get(n)
          gn = M.piece_grid(lw.piece, lw.level)
        end
        if H.over(g, w[2], gn, w[3]) then
          local own = c.bridges:has(cell)
          local piece = piece_of(cell):match("^[^:]*")
          local bnd
          if H.BANDS[piece] then bnd = piece:sub(1, 1) end
          local part = 0
          local skip = false
          if not own and hand[cell] == "wall" and level_of(cell) ~= nil and wall_south(cell) == nil then
            own = true
          elseif not own and built(cell) then
            if v.drawn_wall(cell) then
              own = true
              part = M.wall_from(art, c:metatile(cell), v.water_colours(lid))
            elseif level_of(cell) ~= nil and wall_south(cell) ~= nil then
              rec[4] = wall_south(cell)
              rec[5] = 0xFF
              rec[6] = bor(rec[6], M.BLOCK_WALLS)
              skip = true
            end
          end
          if not skip then
            if own then rec[4] = c:metatile(cell)
            elseif bnd then rec[4] = M.side_face(c, cell, bnd)
            else rec[4] = face_of[lid] end
            if part ~= 0 then rec[5] = bor(0xF0, part) else rec[5] = 0xFF end
            rec[6] = bor(rec[6], M.BLOCK_WALLS)
          end
        end
      end
    end
    local hand_mask
    if v.has_masks then hand_mask = v.hand_masks[M.own_tile_key(lid, lx, ly)] end
    if hand_mask ~= nil and (c.bridges:has(cell) or c.cave_decks:has(cell) or c.rails:has(cell)
                             or lower:has(cell) or decks[cell] ~= nil) then
      hand_mask = nil
    end
    local rough_band = c.rough:has(cell) and H.BANDS[piece_of(cell)] ~= nil
    local mask
    if (rockish or ctx.drawn_rock[cell] ~= nil) and not c:is_stair(cell) and not c:muddy(cell)
        and not c.cheeks:has(cell) then
      local ok = rough_band
      if not ok then
        ok = not c.rough:has(cell)
        if ok then
          for _, n in ipairs(c:_four(cell)) do
            if c.rough:has(n) then ok = false; break end
          end
        end
      end
      if ok then mask = gr._cut_mask(art, roles, lx, ly, ctx.local_rock[lid] or {}) end
    end
    local aliased = art.own_metatile ~= nil
    if mask and aliased and not rough_band then
      local m = c:metatile(cell)
      local head = M.twin(art, m)
      if head ~= m and H.HEADS[head] then
        local west = H.HEADS[head] == "W"
        mask = {}
        for j = 0, 15 do
          local bits = 0
          for i = 0, 15 do
            local on
            if west then on = i + j <= 15 else on = i >= j end
            if on then bits = bits + lshift(1, i) end
          end
          mask[j + 1] = bits
        end
      end
    end
    if mask and c.src:has(xy(x, y + 1)) and c:role(xy(x, y + 1)) == "tree" and M.is_face(c, cell) then
      mask = nil
    end
    if mask and rockish and not c:is_stair(cell) and not c:muddy(cell) and not c.cheeks:has(cell)
        and H.BANDS_CORNERS[piece_of(cell)] then
      local open_sides = {}
      for _, dn in ipairs({ { "N", xy(x, y - 1) }, { "S", xy(x, y + 1) }, { "W", xy(x - 1, y) }, { "E", xy(x + 1, y) } }) do
        local n = dn[2]
        local ns = c.src:get(n)
        if ns ~= nil and ns[1] == lid then
          local kn = c.kind:get(n)
          if kn ~= ROCK and kn ~= TOP and c:role(n) ~= "tree" then open_sides[#open_sides + 1] = dn[1] end
        end
      end
      local grey = M.outline(art, c:metatile(cell), mask, open_sides)
      if grey ~= nil and H.anybits(grey) then
        local nm = {}
        for j = 1, 16 do nm[j] = band(mask[j], bnot(grey[j])) end
        mask = nm
        if not H.anybits(mask) then mask = nil end
      end
    end
    local low = M.low_side(c, cell)
    local head
    if rockish then head = M.head_of(art, c:metatile(cell)) end
    if head ~= nil and not (rough_band and H.anybits(mask)) and (H.anybits(mask) or H.anybits(low)) then
      mask, low = M.head_mask(head), nil
    end
    local boulder_band = piece_of(cell)
    if head == nil and H.BOULDER_HEAD[M.twin(art, c:metatile(cell))] and (boulder_band == "W" or boulder_band == "E") then
      head = M.HEAD_DRAWN[boulder_band]
      mask, low = M.head_mask(head), nil
    end
    local side = c.band:get(cell)
    local foot
    if head ~= nil and mask ~= nil then foot = H.gmin(g) end
    if low and side and c.band:get(side == "W" and xy(x - 1, y) or xy(x + 1, y)) == side then
      low = nil
    elseif low and side and M.face_goes_on(c, side == "W" and xy(x - 1, y) or xy(x + 1, y), side) then
      low = nil
    end
    if low and H.anybits(low) then
      local base = mask or H.ZERO16
      local nm = {}
      for j = 1, 16 do nm[j] = bor(base[j], low[j]) end
      mask = nm
      foot = H.gmin(g)
    end
    -- the back of a rim over a lower terrace: cut along its lip
    local lip_only = false
    local nn = xy(x, y - 1)
    if head == nil and not H.anybits(mask) and c.rim:has(cell) and rockish and grids:has(nn)
        and not c.cheeks:has(cell) and not c.rough:has(cell) and not c:is_stair(cell) and not c:muddy(cell) then
      local back = H.edge_min(grids:get(nn), "S")
      if not c.band:get(nn) and not H.BANDS[piece_of(nn)] and H.edge_min(g, "N") - back >= LEVEL / 2 then
        local lm = M.lip_mask(art, c:metatile(cell))
        if lm ~= nil and H.anybits(M.edge_strip(lm)) then
          lip_only = not H.anybits(mask)
          local base = mask or H.ZERO16
          local nm = {}
          for j = 1, 16 do nm[j] = bor(base[j], lm[j]) end
          mask = nm
          if foot == nil or back < foot then foot = back end
        end
      end
    end
    if hand_mask ~= nil then
      local hm = {}
      for j = 1, 16 do hm[j] = hand_mask[j] end
      mask, head, foot, lip_only = hm, nil, nil, false
    end
    local function opening(m)      -- (min edge of the cells a mask's cut touches)
      local list = {}
      local anyW, anyE = false, false
      for j = 1, 16 do
        if band(m[j], 1) ~= 0 then anyW = true end
        if band(rshift(m[j], 15), 1) ~= 0 then anyE = true end
      end
      for _, t in ipairs({ { xy(x, y - 1), "S", m[1] ~= 0 }, { xy(x, y + 1), "N", m[16] ~= 0 },
                           { xy(x - 1, y), "E", anyW }, { xy(x + 1, y), "W", anyE } }) do
        if t[3] and grids:has(t[1]) then list[#list + 1] = H.edge_min(grids:get(t[1]), t[2]) end
      end
      return list
    end
    if mask and H.anybits(mask) then
      local grounds = {}
      for _, n in ipairs({ xy(x, y - 1), xy(x - 1, y), xy(x + 1, y), xy(x, y + 1) }) do
        if sol.flat:has(n) then
          local kn = c.kind:get(n)
          if kn == GROUND or kn == UNKNOWN then
            local fv = sol.flat:get(n)
            if grids:has(n) and c.jumps:has(n) then fv = math.max(fv, H.gmin(grids:get(n))) end
            grounds[#grounds + 1] = fv
          end
        end
      end
      if ctx.drawn_rock[cell] ~= nil then
        foot = ctx.drawn_rock[cell]
      elseif foot == nil then
        if #grounds > 0 then
          foot = grounds[1]
          for k = 2, #grounds do if grounds[k] < foot then foot = grounds[k] end end
        else
          foot = H.gmin(g)
        end
      elseif #grounds > 0 then
        for k = 1, #grounds do if grounds[k] < foot then foot = grounds[k] end end
      end
      if head ~= nil and ctx.drawn_rock[cell] == nil and not c.rough:has(cell) then
        local beside = opening(mask)
        if #beside > 0 then
          local mb = beside[1]
          for k = 2, #beside do if beside[k] < mb then mb = beside[k] end end
          if mb < foot then foot = mb end
        end
      end
      if hand_mask ~= nil then
        local opens = opening(mask)
        local f = H.gmin(g)
        for _, o in ipairs(opens) do if o < f then f = o end end
        foot = f
      end
      local lifted = 0
      for j = 0, 15 do
        local row = mask[j + 1]
        if row ~= 0 then
          for i = 0, 15 do
            if band(rshift(row, i), 1) ~= 0 and M._sample(g, i + 0.5, j + 0.5) - foot > M.CUT_LIFT then
              lifted = lifted + 1
            end
          end
        end
      end
      if lifted >= 4 or hand_mask ~= nil then
        local drawn = mask
        if hand_mask == nil then mask = M.edge_strip(mask) end
        rec[1], rec[2] = mask, foot
        local seen = art
        if aliased then seen = gr.own_art(lid) end
        if lip_only then
          rec[3] = M.behind(c, out, cell, lid, grids, foot)
          if gr._plain_background(art, art:metatile(lx, ly), drawn, rec[3]) then
            rec[6] = bor(rec[6], M.PLAIN)
          end
        else
          local past, content
          if seen ~= art then
            past = ctx.past_alias[lid]
            content = past
          else
            past = ctx.past_plain[lid]
            content = ctx.content_plain[lid]
          end
          local ground = gr._behind(seen, roles, lx, ly, past, drawn, seen ~= art, content, M.OUTLINE_GREY)
          if ground ~= nil and gr._plain_background(seen, seen:metatile(lx, ly), drawn, ground) then
            rec[6] = bor(rec[6], M.PLAIN)
          end
          if seen ~= art and ground ~= nil then ground = H.alias_get(art, ground) end
          if ground == nil then rec[3] = false else rec[3] = ground end
        end
        if rec[4] ~= false then
          local bits = 0
          for k = 0, 3 do
            for j = 4 * k, 4 * k + 3 do
              if band(mask[j + 1], 1) == 0 then bits = bor(bits, lshift(1, k)) end
              if band(rshift(mask[j + 1], 15), 1) == 0 then bits = bor(bits, lshift(1, 4 + k)) end
            end
          end
          rec[5] = bits
          rec[6] = band(rec[6], bnot(M.BLOCK_WALLS))
        end
      end
    end
    -- its back over lower ground: that ground runs on under it
    if rec[1] == false and grids:has(nn) then
      local gn = grids:get(nn)
      local north = M.edge(gn, "S")
      if H.over(g, "N", gn, "S") then
        rec[1] = "fill"
        local mn = north[1]
        for k = 2, #north do if north[k] < mn then mn = north[k] end end
        rec[2] = mn
        rec[3] = M.behind(c, out, cell, lid, grids, rec[2])
        local piece = piece_of(nn)
        local side2 = c.band:get(nn)
        if side2 == nil and H.BANDS[piece] then side2 = piece:sub(1, 1) end
        if side2 and c.src:get(nn)[1] == lid then
          local ok = true
          local eN = M.edge(g, "N")
          for k = 1, N + 1 do if not (north[k] <= eN[k] + 0.5) then ok = false; break end end
          if ok then
            for j = 1, N + 1 do
              for i = 1, N + 1 do
                if not (abs(gn[j][i] - gn[N + 1][i]) <= 1.0) then ok = false; break end
              end
              if not ok then break end
            end
          end
          if ok then
            rec[6] = bor(rec[6], M.GOES_ON)
            local on = out:get(nn)
            if on ~= nil and type(on[1]) == "table" and rec[4] == false then
              rec[4] = M.side_face(c, nn, side2)
              rec[6] = bor(rec[6], M.GOES_ON_FACE)
            elseif on ~= nil and band(on[6], M.FACE_TOP) ~= 0 and on[4] ~= false and rec[4] == false then
              rec[4] = on[4]
              rec[6] = bor(rec[6], M.GOES_ON_FACE)
            end
          end
        end
      end
    end
    local under = sol.under and sol.under:get(cell)
    local sy = y + 1
    while c.bridges:has(xy(x, sy)) do sy = sy + 1 end
    local south = xy(x, sy)
    local ks = c.kind:get(south)
    local over_rock = (ks == ROCK or ks == TOP) and grids:has(south)
      and H.gmin(g) - H.gmin(grids:get(south)) >= LEVEL - 0.5
    local bridge = c.bridges:has(cell)
    local band_under = 0
    if (bridge and under == nil and over_rock) or c.rails:has(cell) then
      for _, nf in ipairs({ { xy(x, y - 1), M.GOES_ON }, { xy(x, y + 1), M.GOES_ON_SOUTH } }) do
        local n = nf[1]
        local p = pieces:get(n)
        if not c.bridges:has(n) and not c.rails:has(n) and grids:has(n) and p ~= nil and H.BANDS[p[1]] then
          band_under = nf[2]
          break
        end
      end
    end
    local floor_under
    if c.cave_decks:has(cell) then
      local ends = {}
      for _, dy in ipairs({ -1, 1 }) do
        local ny = y + dy
        while c.cave_decks:has(xy(x, ny)) do ny = ny + dy end
        local n = xy(x, ny)
        if grids:has(n) and c:walked(n) and not c.bridges:has(n) then ends[#ends + 1] = n end
      end
      local deck_low = H.gmin(g)
      local low2 = {}
      for _, n in ipairs(ends) do
        if H.gmax(grids:get(n)) < deck_low - 0.5 then low2[#low2 + 1] = n end
      end
      if #low2 > 0 then floor_under = H.argmin(low2, function(n) return H.gmin(grids:get(n)) end) end
    end
    if floor_under ~= nil then
      rec[1], rec[2], rec[3] = "fill", H.gmin(grids:get(floor_under)), c:metatile(floor_under)
      rec[4], rec[5] = c:metatile(cell), 0xFF
      rec[6] = bor(band(rec[6], bnot(M.BLOCK_WALLS)), M.THIN_DECK)
    elseif band_under ~= 0 then
      local from = band_under == M.GOES_ON and xy(x, y - 1) or xy(x, y + 1)
      rec[1], rec[2], rec[3] = "fill", H.gmin(grids:get(from)), false
      rec[4] = c:metatile(cell)
      rec[5] = 0xFF
      rec[6] = bor(band(rec[6], bnot(M.BLOCK_WALLS)), band_under, M.THIN_DECK)
    elseif bridge and (under == "rock" or (under ~= "open" and over_rock)) then
      rec[4] = face_of[lid]
      rec[5] = 0xFF
      rec[6] = bor(rec[6], M.BLOCK_WALLS)
    elseif bridge then
      local unders = {}
      for _, w in ipairs({ { xy(x - 1, y), "W", "E" }, { xy(x + 1, y), "E", "W" }, { xy(x, y + 1), "S", "N" } }) do
        local n = w[1]
        if grids:has(n) and H.over(g, w[2], grids:get(n), w[3]) then unders[#unders + 1] = n end
      end
      local thin = false
      if rec[4] ~= false then
        thin = true
        for _, n in ipairs(unders) do
          if not (c:water(n) or c.bridges:has(n)) then thin = false; break end
        end
        if not thin and v.planks:has(cell) then thin = true end
      end
      if thin then rec[6] = bor(rec[6], M.THIN_DECK) end
      local lows = {}
      for _, n in ipairs({ xy(x, y + 1), xy(x - 1, y), xy(x + 1, y), xy(x, y - 1) }) do
        if grids:has(n) and not c.bridges:has(n) and c:water(n) then lows[#lows + 1] = n end
      end
      if #lows > 0 then
        local bn = H.argmin(lows, function(n) return H.gmin(grids:get(n)) end)
        local bottom = H.gmin(grids:get(bn))
        if thin and rec[1] == false and bottom < H.gmin(g) - 0.5 then
          rec[1], rec[2], rec[3] = "fill", bottom, c:metatile(bn)
        end
      end
    elseif decks[cell] ~= nil then
      rec[1], rec[2], rec[3] = "fill", decks[cell][1], decks[cell][2]
      rec[4], rec[5], rec[6] = c:metatile(cell), 0xFF, M.THIN_DECK
    end
    local floating = lower:has(cell) and under == "open"
    if lower:has(cell) and (level_of(cell) ~= nil or floating) then
      local lw = lower:get(cell)
      local bg = M.piece_grid(lw.piece, lw.level)
      local ok = true
      for j = 1, N + 1 do
        for i = 1, N + 1 do if not (bg[j][i] <= g[j][i] + 0.5) then ok = false end end
      end
      if ok then
        rec[1], rec[2] = "fill", H.gmin(bg)
        if rec[3] == false then
          if decks[cell] ~= nil then rec[3] = decks[cell][2] else rec[3] = face_of[lid] end
        end
        rec[4], rec[5] = c:metatile(cell), 0xFF
        rec[6] = bor(band(rec[6], bnot(bor(M.BLOCK_WALLS, M.GOES_ON, M.GOES_ON_SOUTH, M.GOES_ON_FACE))), M.THIN_DECK)
      end
    end
    if rec[4] == false and (c:role(cell) == "tree" or c:crown(cell)) and H.gmax(g) - H.gmin(g) == LEVEL then
      local pk = piece_of(cell)
      if H.BANDS[pk] then rec[4] = M.side_face(c, cell, pk:sub(1, 1)) else rec[4] = face_of[lid] end
      rec[6] = bor(rec[6], M.FACE_TOP)
    end
    if rec[1] ~= false or rec[4] ~= false then return rec end
    return nil
  end

  -- first of `list` with the least f(n) (Python min(list, key=f))          -- e3dsterr2
  function H.argmin(list, f)
    local best, bv
    for _, n in ipairs(list) do
      local v = f(n)
      if bv == nil or v < bv then best, bv = n, v end
    end
    return best
  end
  H.BUILT_ROLES = { floor = true, stair = true, fence = true, cliff = true, shelf = true }
  H.WALL_ROLES = { fence = true, cliff = true, shelf = true }
  function H.sorted_myx(cells)       -- key (-y, x)
    table.sort(cells, function(a, b)
      local ax, ay = unxy(a)
      local bx, by = unxy(b)
      if ay ~= by then return ay > by end
      return ax < bx
    end)
    return cells
  end
  function H.edge_min(g, side)
    local e = M.edge(g, side)
    local m = e[1]
    for q = 2, #e do if e[q] < m then m = e[q] end end
    return m
  end
  function H.edge_max(g, side)
    local e = M.edge(g, side)
    local m = e[1]
    for q = 2, #e do if e[q] > m then m = e[q] end end
    return m
  end

  -- 3410f93 records(sol) (a rewrite: what is built, planks, decks, the     -- e3dsterr2
  -- hand's under/below/masks, cave decks, lips, rails ...)
  function H.records_v2(sol)
    local c, grids, pieces = sol.cells, sol.grids, sol.pieces
    local hand_masks = sol.masks or {}
    local has_masks = next(hand_masks) ~= nil
    local ctx = { local_rock = {}, drawn_rock = {}, face_of = {}, past_alias = {}, past_plain = {}, content_plain = {} }
    local local_rock, drawn_rock, face_of = ctx.local_rock, ctx.drawn_rock, ctx.face_of
    local local_falls, past_rims, houses = {}, {}, {}
    for cell, k in c.kind:items() do
      if k == ROCK or k == TOP then
        local s = c.src:get(cell)
        local t = local_rock[s[1]]
        if t == nil then t = {}; local_rock[s[1]] = t end
        t[xy(s[2], s[3])] = true
        if k == ROCK then
          local f = local_falls[s[1]]
          if f == nil then f = {}; local_falls[s[1]] = f end
          f[xy(s[2], s[3])] = true
        end
      end
    end
    for cell in c.rim:iter() do
      local s = c.src:get(cell)
      local t = past_rims[s[1]]
      if t == nil then t = {}; past_rims[s[1]] = t end
      t[xy(s[2], s[3])] = true
    end
    for cell in c.src:items() do
      local r = c:role(cell)
      if c:house(cell) or r == "wall" or r == "signpost" or r == "fence" or r == "shelf" then
        local s = c.src:get(cell)
        local t = houses[s[1]]
        if t == nil then t = {}; houses[s[1]] = t end
        t[xy(s[2], s[3])] = true
      end
    end
    for cell, g in grids:items() do
      local k = c.kind:get(cell)
      if not (k == ROCK or k == TOP or c.keep:has(cell) or c.bridges:has(cell) or not c:water(cell)) then
        local x, y = unxy(cell)
        local low
        for _, ns in ipairs({ { xy(x - 1, y), "E" }, { xy(x + 1, y), "W" }, { xy(x, y - 1), "S" }, { xy(x, y + 1), "N" } }) do
          local n = ns[1]
          if grids:has(n) then
            local kn = c.kind:get(n)
            if kn ~= ROCK and kn ~= TOP then
              local v
              if c.falls:has(n) then v = H.edge_min(grids:get(n), ns[2]) else v = H.gmin(grids:get(n)) end
              if low == nil or v < low then low = v end
            end
          end
        end
        if low ~= nil and not (H.gmax(g) < low + LEVEL - 0.5) then
          local lid = c.src:get(cell)[1]
          if M.drawn_rock_pixels(c.arts[lid], c:metatile(cell)) >= 32 then drawn_rock[cell] = low end
        end
      end
    end
    for _, mem in ipairs(c.members) do
      local lid = mem[1]
      local art = c.arts[lid]
      local drawn = {}
      for y = 0, art.h - 1 do
        for x = 0, art.w - 1 do drawn[art:metatile(x, y)] = true end
      end
      local f = M.FACES[1]
      for _, m in ipairs(M.FACES) do if drawn[m] then f = m; break end end
      face_of[lid] = f
      local lr, pr, hs, lf = local_rock[lid] or {}, past_rims[lid] or {}, houses[lid] or {}, local_falls[lid] or {}
      ctx.past_alias[lid] = H.union(H.union(lr, pr), hs)
      ctx.past_plain[lid] = H.union(lr, hs)
      ctx.content_plain[lid] = H.union(lf, pr)
    end
    -- the hand's word under a cell; a cell with a ground laid under it is a deck
    local hand = {}
    local under_od = sol.under or pyx.odict()
    for cell, u in under_od:items() do hand[cell] = u end
    local lower = sol.below or pyx.odict()
    for cell in lower:items() do hand[cell] = "open" end

    local function built(cell, plank)
      if hand[cell] == "rock" then return false end
      local k = c.kind:get(cell)
      return (k == GROUND or (k == UNKNOWN and c.props:has(cell)))
        and not c.ledges:has(cell) and not c.keep:has(cell)
        and not c.bridges:has(cell) and not c:water(cell) and not c:house(cell)
        and H.BUILT_ROLES[c:role(cell)] ~= nil
        and (not c:crown(cell) or c.rails:has(cell) or plank == true)
    end
    local water_of = {}
    local function water_colours(lid)
      local w = water_of[lid]
      if w == nil then
        local art, roles = c.arts[lid], c.roles_of[lid]
        w = {}
        local ms = {}
        for j = 0, art.h - 1 do
          for i = 0, art.w - 1 do
            if roles:role_at(i, j) == "water" then ms[art:metatile(i, j)] = true end
          end
        end
        for m in pairs(ms) do
          for _, p in ipairs(gr._rgb_data(art:cell_image(m))) do w[p] = true end
        end
        water_of[lid] = w
      end
      return w
    end
    local function level_of(cell)
      local g = grids:get(cell)
      local lo, hi = H.gmin(g), H.gmax(g)
      if hi - lo < 0.5 then return lo end
      return nil
    end
    local drawn_wall
    drawn_wall = function(cell)
      if not (grids:has(cell) and built(cell) and level_of(cell) == nil) then return false end
      local r = c:role(cell)
      if H.WALL_ROLES[r] then return true end
      if r == "stair" then
        local x, y = unxy(cell)
        for _, n in ipairs({ xy(x - 1, y), xy(x + 1, y) }) do
          if c:role(n) ~= "stair" and drawn_wall(n) then return true end
        end
      end
      return false
    end
    local function wall_south(cell)
      local h = level_of(cell)
      local x, y = unxy(cell)
      if c.rails:has(cell) then return nil end
      for k = 1, 12 do
        local n = xy(x, y + k)
        if not grids:has(n) or not built(n) then return nil end
        if drawn_wall(n) then
          if abs(H.gmax(grids:get(n)) - h) < 0.5 then return c:metatile(n) end
          return nil
        end
        local ln = level_of(n)
        if ln == nil then ln = h + LEVEL end
        if abs(ln - h) >= 0.5 then return nil end
      end
      return nil
    end
    local function clear_of(cell, dy, h)
      local cx, cy = unxy(cell)
      for k = 1, 3 do
        local n = xy(cx, cy + dy * k)
        if not grids:has(n) then return false end
        local gn = grids:get(n)
        if H.gmax(gn) <= h - LEVEL + 0.5 then return true end
        local p = pieces:get(n)
        if H.gmin(gn) <= h - LEVEL + 0.5 and p ~= nil and H.BANDS[p[1]] then return true end
        local ln = level_of(n)
        if not (c.bridges:has(n) or (built(n, true) and ln ~= nil and abs(ln - h) < 0.5)) then return false end
      end
      return false
    end
    -- a bridge's planks past the cells the game calls bridge
    local planks = pyx.xyset()
    local starts = c.bridges:list()
    table.sort(starts)
    for _, start in ipairs(starts) do
      if grids:has(start) and level_of(start) ~= nil then
        local h = level_of(start)
        local sx, sy = unxy(start)
        local slid = c.src:get(start)[1]
        for _, dx in ipairs({ -1, 1 }) do
          local nx = sx + dx
          while true do
            local n = xy(nx, sy)
            if not (grids:has(n) and not c.bridges:has(n) and not planks:has(n) and not c.rails:has(n)
                    and built(n, true) and level_of(n) ~= nil and abs(level_of(n) - h) < 0.5
                    and c.src:get(n)[1] == slid and wall_south(n) == nil
                    and clear_of(n, -1, h) and clear_of(n, 1, h)) then break end
            planks:add(n)
            nx = nx + dx
          end
        end
      end
    end
    c.bridges:update(planks)
    -- a built floor a level or more straight over the water: a deck
    local decks = {}
    local function wet(cell, sides)
      local h = level_of(cell)
      local low = {}
      for _, n in ipairs(sides) do
        if grids:has(n) and not c.bridges:has(n) and c:water(n) and h - H.gmax(grids:get(n)) >= LEVEL - 0.5 then
          low[#low + 1] = n
        end
      end
      if #low == 0 then return nil end
      return H.argmin(low, function(n) return H.gmin(grids:get(n)) end)
    end
    local function wes(cell) local x, y = unxy(cell); return { xy(x - 1, y), xy(x + 1, y), xy(x, y + 1) } end
    local function north(cell) local x, y = unxy(cell); return { xy(x, y - 1) } end
    local function water_at(n) return { H.gmin(grids:get(n)), c:metatile(n) } end
    local order = H.sorted_yx(grids:keys())
    for _, cell in ipairs(order) do
      local hc = hand[cell]
      if not (hc == "rock" or hc == "wall" or level_of(cell) == nil)
          and not (hc ~= "open" and (not built(cell) or wall_south(cell) ~= nil)) then
        local n = wet(cell, wes(cell))
        if n == nil and c.rails:has(cell) then
          local h = level_of(cell)
          local x, y = unxy(cell)
          local low = {}
          for _, m in ipairs({ xy(x - 1, y), xy(x + 1, y), xy(x, y + 1), xy(x, y - 1) }) do
            if grids:has(m) and not c.rails:has(m) and built(m) and level_of(m) ~= nil
                and h - level_of(m) >= LEVEL - 0.5 then low[#low + 1] = m end
          end
          if #low > 0 then n = H.argmin(low, level_of) end
        end
        if n ~= nil then decks[cell] = water_at(n) end
      end
    end
    local edges, ekeys = {}, {}
    for cell, v in pairs(decks) do edges[cell] = v; ekeys[#ekeys + 1] = cell end
    H.sorted_yx(ekeys)
    for _, cell in ipairs(ekeys) do
      local cx, cy = unxy(cell)
      local lc = level_of(cell)
      local clid = c.src:get(cell)[1]
      for _, d in ipairs({ { 1, 0 }, { 0, -1 } }) do
        local dx, dy = d[1], d[2]
        local run = {}
        local nx, ny = cx + dx, cy + dy
        local n = xy(nx, ny)
        while #run < M.SPAN and grids:has(n) and edges[n] == nil and built(n)
            and level_of(n) ~= nil and abs(level_of(n) - lc) < 0.5
            and c.src:get(n)[1] == clid and wall_south(n) == nil do
          run[#run + 1] = n
          if dy ~= 0 and wet(n, north(n)) ~= nil then break end
          nx, ny = nx + dx, ny + dy
          n = xy(nx, ny)
        end
        if #run > 0 then
          local far
          if dy == 0 and edges[n] ~= nil and abs(level_of(n) - lc) < 0.5 then
            far = edges[n]
          elseif dy ~= 0 and wet(run[#run], north(run[#run])) ~= nil then
            far = water_at(wet(run[#run], north(run[#run])))
          end
          if far ~= nil then
            for k0, m in ipairs(run) do
              if hand[m] ~= "rock" and hand[m] ~= "wall" then
                if 2 * (k0 - 1) < #run then decks[m] = edges[cell] else decks[m] = far end
              end
            end
          end
        end
      end
    end
    -- the cells the hand calls open: decks all of them
    local opened, okeys = {}, {}
    for cell, u in pairs(hand) do
      if u == "open" and grids:has(cell) and not c.bridges:has(cell) and level_of(cell) ~= nil then
        opened[cell] = true
        if decks[cell] == nil then okeys[#okeys + 1] = cell end
      end
    end
    H.sorted_yx(okeys)
    for _, cell in ipairs(okeys) do
      local h = level_of(cell)
      local seen, queue, qh = { [cell] = true }, { cell }, 1
      while qh <= #queue do
        local x, y = unxy(queue[qh]); qh = qh + 1
        local around = { xy(x, y + 1), xy(x - 1, y), xy(x + 1, y), xy(x, y - 1) }
        local low = {}
        for _, n in ipairs(around) do
          if grids:has(n) and not opened[n] and h - H.gmax(grids:get(n)) >= LEVEL - 0.5 then low[#low + 1] = n end
        end
        if #low > 0 then
          decks[cell] = water_at(H.argmin(low, function(n) return H.gmin(grids:get(n)) end))
          break
        end
        for _, n in ipairs(around) do
          if opened[n] and not seen[n] and abs(level_of(n) - h) < 0.5 then
            seen[n] = true
            queue[#queue + 1] = n
          end
        end
      end
    end
    local out = pyx.odict()
    for _, cell in ipairs(order) do
      local rec = H.record_cell_v2(c, sol, cell, out, ctx, {
        hand = hand, lower = lower, decks = decks, planks = planks, built = built, level_of = level_of,
        drawn_wall = drawn_wall, wall_south = wall_south, water_colours = water_colours,
        has_masks = has_masks, hand_masks = hand_masks })
      if rec ~= nil then out:set(cell, rec) end
    end
    -- a deck's planks behind the row whose edge is seen are the deck too
    local bl = {}
    for cell in c.bridges:iter() do if out:has(cell) then bl[#bl + 1] = cell end end
    H.sorted_myx(bl)
    for _, cell in ipairs(bl) do
      local x, y = unxy(cell)
      local s = xy(x, y + 1)
      local rec, south = out:get(cell), out:get(s)
      if rec[1] == "fill" and band(rec[6], bor(M.THIN_DECK, M.GOES_ON, M.GOES_ON_SOUTH)) == 0 and rec[4] == false
          and c.bridges:has(s) and south ~= nil and band(south[6], M.THIN_DECK) ~= 0
          and abs(H.gmin(grids:get(cell)) - H.gmin(grids:get(s))) < 0.5 then
        rec[6] = bor(rec[6], M.THIN_DECK)
      end
    end
    -- the water under a deck is the water drawn south of it, under all its rows
    for _, cell in ipairs(bl) do
      local x, y = unxy(cell)
      local s = xy(x, y + 1)
      local rec, south = out:get(cell), out:get(s)
      local ey = y + 1
      while c.bridges:has(xy(x, ey)) do ey = ey + 1 end
      local e = xy(x, ey)
      if rec[1] == "fill" and band(rec[6], M.THIN_DECK) ~= 0 and rec[3] ~= false and c.bridges:has(s)
          and south ~= nil and south[1] == "fill" and band(south[6], M.THIN_DECK) ~= 0 and south[3] ~= false
          and abs(rec[2] - south[2]) < 0.5 and grids:has(e) and c:water(e) then
        rec[3] = south[3]
      end
    end
    -- beside a thin deck
    local thin = {}
    for cell, rec in out:items() do
      if band(rec[6], M.THIN_DECK) ~= 0 then thin[#thin + 1] = cell end
    end
    for _, cell in ipairs(thin) do
      local x, y = unxy(cell)
      local ns = { xy(x - 1, y), xy(x + 1, y) }
      if decks[cell] ~= nil then ns[3] = xy(x, y - 1) end
      for _, n in ipairs(ns) do
        local _, nyy = unxy(n)
        if grids:has(n) and not (nyy ~= y and (decks[n] ~= nil or c:water(n))) then
          local other = out:get(n)
          if other == nil then other = H.newrec(); out:set(n, other) end
          if band(other[6], M.THIN_DECK) == 0 then
            if c.bridges:has(n) then
              other[6] = bor(other[6], M.THIN_DECK)
              other[6] = band(other[6], bnot(M.BLOCK_WALLS))
            end
            if other[4] == false then
              if c.bridges:has(n) then
                other[4] = c:metatile(n)
              elseif built(n) and level_of(n) ~= nil then
                other[4] = wall_south(n) or c:metatile(n)
              else
                other[4] = face_of[c.src:get(n)[1]]
              end
            end
            if not H.truthy(other[5]) then other[5] = 0xFF end
          end
        end
      end
    end
    -- under rock standing over the ground round it, the lowest ground runs on
    for _, cell in ipairs(order) do
      local k = c.kind:get(cell)
      if (k == ROCK or k == TOP or k == UNKNOWN) and not c.keep:has(cell) then
        local rec = out:get(cell)
        if not (rec ~= nil and rec[1] ~= false) then
          local x, y = unxy(cell)
          local lid = c.src:get(cell)[1]
          local near
          for i = -1, 1 do
            for j = -1, 1 do
              local n = xy(x + i, y + j)
              if grids:has(n) and n ~= cell and c.src:get(n)[1] == lid then
                local v = H.gmin(grids:get(n))
                if near == nil or v < near then near = v end
              end
            end
          end
          if near ~= nil and not (near > H.gmin(grids:get(cell)) - 0.5) then
            if rec == nil then rec = H.newrec(); out:set(cell, rec) end
            local b = M.behind(c, out, cell, lid, grids, near)
            rec[1], rec[2], rec[3] = "fill", near, b
          end
        end
      end
    end
    -- a back k levels over the ground behind it: k rows of fill
    local chosen = sol.behind or pyx.odict()
    local carried = pyx.odict()
    sol.behind_carried = carried
    local items = {}
    for cell, rec in out:items() do items[#items + 1] = { cell, rec } end
    table.sort(items, function(a, b)
      local ax, ay = unxy(a[1])
      local bx, by = unxy(b[1])
      if ay ~= by then return ay < by end
      return ax < bx
    end)
    for _, e in ipairs(items) do
      local cell, rec = e[1], e[2]
      local x, y = unxy(cell)
      local nn = xy(x, y - 1)
      local go = rec[1] == "fill" or (type(rec[1]) == "table" and grids:has(nn)
                                      and abs(H.edge_min(grids:get(nn), "S") - rec[2]) < 0.5)
      if go and not (rec[1] ~= "fill" and rec[3] == false) then
        local rise = H.edge_max(grids:get(cell), "N") - rec[2]
        local lid = c.src:get(cell)[1]
        for k = 1, py.int(floor((rise + 2.5) / LEVEL)) do
          local n = xy(x, y + k)
          if not grids:has(n) or c.src:get(n)[1] ~= lid then break end
          if H.gmin(grids:get(n)) <= rec[2] + 0.5 then break end
          local m = out:get(n)
          if m == nil then m = H.newrec(); out:set(n, m) end
          if m[1] == false then
            m[1], m[2], m[3] = "fill", rec[2], rec[3]
            if chosen:has(cell) and not chosen:has(n) then carried:set(n, chosen:get(cell)) end
          end
        end
      end
    end
    -- a canopy over the ground north of its small tree
    for _, cell in ipairs(order) do
      local src = c.src:get(cell)
      local lid = src[1]
      local art = c.arts[lid]
      local cx, cy = unxy(cell)
      local below = xy(cx, cy + 1)
      local m = c:metatile(cell)
      if not (m < vb.NUM_PRIMARY or c.keep:has(cell) or not c.src:has(below) or not M.small_trunk(c, below)) then
        local rows = M.canopy_mask(art, m)
        local rec = out:get(cell)
        if not (rows == nil or (rec ~= nil and (type(rec[1]) == "table" or rec[4] ~= false))) then
          local plate = M.tree_ground(c, cell)
          if plate ~= nil then
            if rec == nil then rec = H.newrec(); out:set(cell, rec) end
            if rec[1] ~= "fill" then rec[2], rec[3] = H.gmin(grids:get(cell)), false end
            rec[1], rec[4], rec[5] = rows, plate, 0
            rec[6] = bor(rec[6], M.CANOPY)
          end
        end
      end
    end
    return out
  end

  function M.records(sol)
    if S.v2 then return H.records_v2(sol) end                                -- e3dsterr2
    local c, grids = sol.cells, sol.grids
    local ctx = { local_rock = {}, drawn_rock = {}, face_of = {}, past_alias = {}, past_plain = {}, content_plain = {} }
    local local_falls, past_rims, houses = {}, {}, {}
    for cell, k in c.kind:items() do
      if k == ROCK or k == TOP then
        local s = c.src:get(cell)
        local t = ctx.local_rock[s[1]]
        if t == nil then t = {}; ctx.local_rock[s[1]] = t end
        t[xy(s[2], s[3])] = true
        if k == ROCK then
          local f = local_falls[s[1]]
          if f == nil then f = {}; local_falls[s[1]] = f end
          f[xy(s[2], s[3])] = true
        end
      end
    end
    for cell in c.rim:iter() do
      local s = c.src:get(cell)
      local t = past_rims[s[1]]
      if t == nil then t = {}; past_rims[s[1]] = t end
      t[xy(s[2], s[3])] = true
    end
    for cell in c.src:items() do
      local r = c:role(cell)
      if c:house(cell) or r == "wall" or r == "signpost" or r == "fence" or r == "shelf" then
        local s = c.src:get(cell)
        local t = houses[s[1]]
        if t == nil then t = {}; houses[s[1]] = t end
        t[xy(s[2], s[3])] = true
      end
    end
    for cell, g in grids:items() do
      local k = c.kind:get(cell)
      if not (k == ROCK or k == TOP or c.keep:has(cell) or c.bridges:has(cell) or not c:water(cell)) then
        local x, y = unxy(cell)
        local low
        for _, n in ipairs(H.four(x, y)) do
          if grids:has(n) then
            local kn = c.kind:get(n)
            if kn ~= ROCK and kn ~= TOP then
              local v = H.gmin(grids:get(n))
              if low == nil or v < low then low = v end
            end
          end
        end
        if low ~= nil and not (H.gmax(g) < low + LEVEL - 0.5) then
          local lid = c.src:get(cell)[1]
          if M.drawn_rock_pixels(c.arts[lid], c:metatile(cell)) >= 32 then ctx.drawn_rock[cell] = low end
        end
      end
    end
    for _, mem in ipairs(c.members) do
      local lid = mem[1]
      local art = c.arts[lid]
      local drawn = {}
      for y = 0, art.h - 1 do
        for x = 0, art.w - 1 do drawn[art:metatile(x, y)] = true end
      end
      local f = M.FACES[1]
      for _, m in ipairs(M.FACES) do if drawn[m] then f = m; break end end
      ctx.face_of[lid] = f
      local lr, pr, hs, lf = ctx.local_rock[lid] or {}, past_rims[lid] or {}, houses[lid] or {}, local_falls[lid] or {}
      ctx.past_alias[lid] = H.union(H.union(lr, pr), hs)
      ctx.past_plain[lid] = H.union(lr, hs)
      ctx.content_plain[lid] = H.union(lf, pr)
    end
    local out = pyx.odict()
    local order = H.sorted_yx(grids:keys())
    for _, cell in ipairs(order) do
      local rec = H.record_cell(c, sol, cell, out, ctx)
      if rec ~= nil then out:set(cell, rec) end
    end
    -- beside a thin deck
    local thin = {}
    for cell, rec in out:items() do
      if band(rec[6], M.THIN_DECK) ~= 0 then thin[#thin + 1] = cell end
    end
    for _, cell in ipairs(thin) do
      local x, y = unxy(cell)
      for _, n in ipairs({ xy(x - 1, y), xy(x + 1, y) }) do
        if grids:has(n) then
          local other = out:get(n)
          if other == nil then other = H.newrec(); out:set(n, other) end
          if band(other[6], M.THIN_DECK) == 0 then
            if c.bridges:has(n) then
              other[6] = bor(other[6], M.THIN_DECK)
              other[6] = band(other[6], bnot(M.BLOCK_WALLS))
            end
            if other[4] == false then
              if c.bridges:has(n) then other[4] = c:metatile(n) else other[4] = ctx.face_of[c.src:get(n)[1]] end
            end
            if not H.truthy(other[5]) then other[5] = 0xFF end
          end
        end
      end
    end
    -- under rock standing over the ground round it, the lowest ground runs on
    for _, cell in ipairs(order) do
      local k = c.kind:get(cell)
      if (k == ROCK or k == TOP or k == UNKNOWN) and not c.keep:has(cell) then
        local rec = out:get(cell)
        if not (rec ~= nil and rec[1] ~= false) then
          local x, y = unxy(cell)
          local lid = c.src:get(cell)[1]
          local near
          for i = -1, 1 do
            for j = -1, 1 do
              local n = xy(x + i, y + j)
              if grids:has(n) and n ~= cell and c.src:get(n)[1] == lid then
                local v = H.gmin(grids:get(n))
                if near == nil or v < near then near = v end
              end
            end
          end
          if near ~= nil and not (near > H.gmin(grids:get(cell)) - 0.5) then
            if rec == nil then rec = H.newrec(); out:set(cell, rec) end
            local b = M.behind(c, out, cell, lid, grids, near)
            rec[1], rec[2], rec[3] = "fill", near, b
          end
        end
      end
    end
    -- a back k levels over the ground behind it: k rows of fill
    local items = {}
    for cell, rec in out:items() do items[#items + 1] = { cell, rec } end
    items = py.sorted(items, function(e)
      local x, y = unxy(e[1])
      return { y, x }
    end)
    for _, e in ipairs(items) do
      local cell, rec = e[1], e[2]
      if rec[1] == "fill" then
        local x, y = unxy(cell)
        local en = M.edge(grids:get(cell), "N")
        local mx = en[1]
        for q = 2, #en do if en[q] > mx then mx = en[q] end end
        local rise = mx - rec[2]
        local lid = c.src:get(cell)[1]
        for k = 1, py.int(floor((rise + 2.5) / LEVEL)) do
          local n = xy(x, y + k)
          if not grids:has(n) or c.src:get(n)[1] ~= lid then break end
          if H.gmin(grids:get(n)) <= rec[2] + 0.5 then break end
          local m = out:get(n)
          if m == nil then m = H.newrec(); out:set(n, m) end
          if m[1] == false then m[1], m[2], m[3] = "fill", rec[2], rec[3] end
        end
      end
    end
    -- a canopy over the ground north of its small tree
    for _, cell in ipairs(order) do
      local src = c.src:get(cell)
      local lid = src[1]
      local art = c.arts[lid]
      local cx, cy = unxy(cell)
      local below = xy(cx, cy + 1)
      local m = c:metatile(cell)
      if not (m < vb.NUM_PRIMARY or c.keep:has(cell) or not c.src:has(below) or not M.small_trunk(c, below)) then
        local rows = M.canopy_mask(art, m)
        local rec = out:get(cell)
        if not (rows == nil or (rec ~= nil and (type(rec[1]) == "table" or rec[4] ~= false))) then
          local plate = M.tree_ground(c, cell)
          if plate ~= nil then
            if rec == nil then rec = H.newrec(); out:set(cell, rec) end
            if rec[1] ~= "fill" then rec[2], rec[3] = H.gmin(grids:get(cell)), false end
            rec[1], rec[4], rec[5] = rows, plate, 0
            rec[6] = bor(rec[6], M.CANOPY)
          end
        end
      end
    end
    return out
  end

  -- ── merge (py 4729-4823) ───────────────────────────────────────────────

  -- 3410f93 below_face: the first of FACES a map's drawing uses             -- e3dsterr2
  function M.below_face(c, lid, art)
    local drawn = {}
    for y = 0, art.h - 1 do
      for x = 0, art.w - 1 do drawn[art:metatile(x, y)] = true end
    end
    for _, f in ipairs(M.FACES) do if drawn[f] then return f end end
    return M.FACES[1]
  end

  -- 3410f93 face_behind_model                                               -- e3dsterr2
  function M.face_behind_model(c, sol, cell)
    local hand = sol.behind and sol.behind:get(cell)
    local g = sol.grids:get(cell)
    if hand == nil or hand < 0 or g == nil or not c:house(cell) then return nil end
    if H.gmax(g) - H.gmin(g) < 0.5 then return nil end
    return hand
  end

  -- 3410f93 merge's cut records of one layout (hand faces, the hand's       -- e3dsterr2
  -- behind, the layer under a deck: relief.under "UNDR")
  function H.merge_cuts_v2(sol, relief, c, lid, lay, art, mine, keep, recs, cuts, base, own, own_xy, recoloured, vkey, keyof)
    local vrf = S.import("voxel_relief_fixes")
    local ck = vrf.ck
    local under = {}
    local behind = sol.behind or pyx.odict()
    local carried = sol.behind_carried or pyx.odict()
    local below = sol.below or pyx.odict()
    for _, cell in ipairs(mine) do
      local s = c.src:get(cell)
      local x, y = s[2], s[3]
      if not keep[ck(x, y)] then
        local hand_face = M.face_behind_model(c, sol, cell)
        local r = recs:get(cell)
        if r ~= nil or hand_face ~= nil then
          local mask, foot, ground, wall, sides, flags
          if r ~= nil then
            mask, foot, ground, wall, sides, flags = r[1], r[2], r[3], r[4], r[5], r[6]
          else
            mask, foot, ground, wall, sides, flags = false, H.gmin(sol.grids:get(cell)), false, false, 0, 0
          end
          if hand_face ~= nil then wall, flags = hand_face, bor(flags, M.FACE_TOP) end
          if art.own_metatile ~= nil then
            ground = own(ground)
            if wall ~= false and (recoloured(x, y) or band(flags, M.CANOPY) ~= 0) then wall = own(wall) end
          end
          local hand = behind:get(cell)
          if hand == nil then hand = carried:get(cell) end
          if hand ~= nil and mask ~= false then
            if hand < 0 then ground = false else ground = hand end
          end
          local k
          if mask == false or mask == "fill" then
            k = vrf.NO_VARIANT
          else
            local m = own_xy(x, y)
            local key = vkey(lay, m, mask)
            if keyof[key] == nil then
              keyof[key] = #relief.variants
              local rows = {}
              for j = 1, #mask do rows[j] = mask[j] end
              relief.variants[#relief.variants + 1] = { lay, m, rows }
            end
            k = keyof[key]
          end
          cuts[vrf.cutkey(lay, x, y)] = { k, py.int(py.round(foot - base)),
            ground == false and vrf.NONE16 or ground, wall == false and vrf.NONE16 or wall, sides, flags }
          local bl = below:get(cell)
          if bl ~= nil and band(flags, M.THIN_DECK) ~= 0 and ground ~= false then
            local face = bl.wall
            if face == nil then
              face = M.below_face(c, lid, art)
              if art.own_metatile ~= nil and recoloured(x, y) then face = own(face) end
            end
            local grid = {}
            for _, row in ipairs(M.piece_grid(bl.piece, bl.level)) do
              for _, v in ipairs(row) do grid[#grid + 1] = v - base end
            end
            under[vrf.cutkey(lay, x, y)] = { ground, (face == nil or face == false) and vrf.NONE16 or face, grid }
          end
        end
      end
    end
    local keepu = {}
    for k, u in pairs(relief.under or {}) do
      local l2 = vrf.uncut(k)
      if l2 ~= lay then keepu[k] = u end
    end
    for k, u in pairs(under) do keepu[k] = u end
    relief.under = keepu
  end

  function M.merge(sol, relief)
    local vrf = S.import("voxel_relief_fixes")
    local c = sol.cells
    local recs = M.records(sol)
    local entries = vb._layouts_json()
    local NP = vb.NUM_PRIMARY
    local function vkey(lay, m, rows)
      local sec = m >= NP and entries[lay].secondary_tileset or "\0"
      return sec .. "|" .. m .. "|" .. table.concat(rows, ",")
    end
    local keyof = {}
    for i, v in ipairs(relief.variants) do keyof[vkey(v[1], v[2], v[3])] = i - 1 end
    local ck = vrf.ck
    local kept = sol.kept or pyx.odict()
    local kept_cuts = sol.kept_cuts or pyx.odict()
    for _, mem in ipairs(c.members) do
      local lid, ox, oy = mem[1], mem[2], mem[3]
      local lay = vrf.layout_index(lid)
      local art = c.arts[lid]
      local aliased = art.own_metatile ~= nil
      local function own_xy(x, y)
        if aliased then return art:own_metatile(x, y) end
        return art:metatile(x, y)
      end
      local function own(m)
        if m == false then return false end
        return gr.terrace_own_id(lid, m)
      end
      local function recoloured(x, y)
        local mine, theirs = 0, 0
        for j = -1, 1 do
          for i = -1, 1 do
            local n = xy(x + i + ox, y + j + oy)
            local ns = c.src:get(n)
            if ns ~= nil and ns[1] == lid then
              local k = c.kind:get(n)
              if k == ROCK or k == TOP then
                if own_xy(x + i, y + j) >= NP then mine = mine + 1 else theirs = theirs + 1 end
              end
            end
          end
        end
        return mine > theirs
      end
      local t = relief.layouts[lay]
      if t == nil then
        t = { w = art.w, h = art.h, flags = vrf.DRAWN, base = 0, cells = {} }
        relief.layouts[lay] = t
      end
      local base = t.base
      local mine = {}
      for cell, s in c.src:items() do
        if s[1] == lid then mine[#mine + 1] = cell end
      end
      local keep = {}
      for _, cell in ipairs(mine) do
        if c.keep:has(cell) then
          local s = c.src:get(cell)
          keep[ck(s[2], s[3])] = true
        end
      end
      local laid, laid_of = {}, {}
      for _, cell in ipairs(mine) do
        if kept:has(cell) then
          local s = c.src:get(cell)
          local k = ck(s[2], s[3])
          if laid_of[k] == nil then laid[#laid + 1] = k end
          laid_of[k] = cell
        end
      end
      local cells = {}
      for k, g in pairs(t.cells) do
        if keep[k] and laid_of[k] == nil then cells[k] = g end
      end
      local function flatg(cell)
        local g, out = sol.grids:get(cell), {}
        for j = 1, #g do
          local r = g[j]
          for i = 1, #r do out[#out + 1] = r[i] - base end
        end
        return out
      end
      local function lifted(g)
        for i = 1, #g do if abs(g[i]) > 0.25 then return true end end
        return false
      end
      for _, k in ipairs(laid) do
        local g = flatg(laid_of[k])
        if lifted(g) or t.cells[k] ~= nil then cells[k] = g end
      end
      for _, cell in ipairs(mine) do
        local s = c.src:get(cell)
        local k = ck(s[2], s[3])
        if not keep[k] then
          local g = flatg(cell)
          local kd = c.kind:get(cell)
          if kd == ROCK or kd == TOP or lifted(g) or recs:has(cell) then cells[k] = g end
        end
      end
      t.cells = cells
      t.flags = bor(t.flags, vrf.DRAWN)
      local cuts = {}
      for k, v in pairs(relief.cuts) do
        local l2, kx, ky = vrf.uncut(k)
        if l2 ~= lay or (keep[ck(kx, ky)] and laid_of[ck(kx, ky)] == nil) then cuts[k] = v end
      end
      for _, k in ipairs(laid) do
        local rec = kept_cuts:get(laid_of[k])
        if rec ~= nil then
          local kx, ky = vrf.unck(k)
          local o = { rec[1], py.int(py.round(rec[2] - base)) }
          for i = 3, #rec do o[i] = rec[i] end
          cuts[vrf.cutkey(lay, kx, ky)] = o
        end
      end
      if S.v2 then                                                           -- e3dsterr2
        H.merge_cuts_v2(sol, relief, c, lid, lay, art, mine, keep, recs, cuts, base, own, own_xy, recoloured, vkey, keyof)
      end
      for _, cell in ipairs(S.v2 and {} or mine) do                          -- e3dsterr2 (v2: merge_cuts_v2)
        local s = c.src:get(cell)
        local x, y = s[2], s[3]
        local r = recs:get(cell)
        if r ~= nil and not keep[ck(x, y)] then
          local mask, foot, ground, wall, sides, flags = r[1], r[2], r[3], r[4], r[5], r[6]
          if aliased then
            ground = own(ground)
            if wall ~= false and (recoloured(x, y) or band(flags, M.CANOPY) ~= 0) then wall = own(wall) end
          end
          local k
          if mask == false or mask == "fill" then
            k = vrf.NO_VARIANT
          else
            local m = own_xy(x, y)
            local key = vkey(lay, m, mask)
            if keyof[key] == nil then
              keyof[key] = #relief.variants
              local rows = {}
              for j = 1, #mask do rows[j] = mask[j] end
              relief.variants[#relief.variants + 1] = { lay, m, rows }
            end
            k = keyof[key]
          end
          cuts[vrf.cutkey(lay, x, y)] = { k, py.int(py.round(foot - base)),
            ground == false and vrf.NONE16 or ground, wall == false and vrf.NONE16 or wall, sides, flags }
        end
      end
      relief.cuts = cuts
    end
    return relief
  end

  -- ── the groups, region_ties, chosen_layouts, apply_file ────────────────

  M.GROUPS = { "LAYOUT_ROUTE104", "LAYOUT_ROUTE105", "LAYOUT_ROUTE106", "LAYOUT_ROUTE116",
               "LAYOUT_SLATEPORT_CITY", "LAYOUT_ROUTE103", "LAYOUT_ROUTE109", "LAYOUT_DEWFORD_TOWN",
               "LAYOUT_ROUTE117", "LAYOUT_ROUTE115",
               "LAYOUT_ROUTE114",
               "LAYOUT_ROUTE123",
               "LAYOUT_PACIFIDLOG_TOWN", "LAYOUT_ROUTE133", "LAYOUT_ROUTE134",
               "LAYOUT_SAFARI_ZONE_NORTH",
               "LAYOUT_ROUTE111", "LAYOUT_ROUTE111_NO_MIRAGE_TOWER",
               "LAYOUT_LAVARIDGE_TOWN" }

  function M.region_ties(name, prep)
    local members = {}
    for lid, p in gr.DRAWN:get(name):items() do members[#members + 1] = { lid, p[1], p[2] } end
    local c = M.Cells(members)
    local runs = M.runs_of(c)
    local comp = M.terraces(c, runs)
    local block = pyx.odict()
    local level = M.solve_levels(c, comp, runs, nil, nil, block)
    local region, big, sizes, W, Hh = prep.region, prep.big, prep.sizes, prep.W, prep.H
    local votes = pyx.odict()
    for cell, t in comp:items() do
      local cx, cy = unxy(cell)
      local pyy, px = cy * 16 + 8, cx * 16 + 8
      if not (pyy >= Hh or px >= W) then
        local r = region[pyy * W + px]
        if r >= 0 and big[r + 1] then
          local got = votes:get(r)
          if got == nil then got = pyx.odict(); votes:set(r, got) end
          H.count(got, { block:get(t), level:get(t) })
        end
      end
    end
    local by_block = pyx.odict()
    for r, got in votes:items() do
      local bl, n = H.most_common(got)
      local total = 0
      for _, v in got:items() do total = total + v end
      if n * 5 >= total * 3 then
        local l = by_block:get(bl[1])
        if l == nil then l = {}; by_block:set(bl[1], l) end
        l[#l + 1] = { r, bl[2] }
      end
    end
    local ties = pyx.odict()
    for _, rs in by_block:items() do
      local best = py.max_by(rs, function(e) return { sizes[e[1] + 1], -e[1] } end)
      local r0, l0 = best[1], best[2]
      for _, e in ipairs(rs) do
        if e[1] ~= r0 then ties:set({ r0, e[1] }, l0 - e[2]) end
      end
    end
    return ties
  end

  -- 3410f93 chosen_layouts: + Birth Island, + every cave (gr.is_cave); ids    -- e3dsterr2
  -- not in layouts.json dropped (3410f93's marks name
  -- LAYOUT_VICTORY_ROAD_HIDDEN_CHAMBER/_PASSAGE, maps our trees don't carry:
  -- upstream dies in LayoutArt; pydrv/terr2.py drops them the same way)
  function H.chosen_layouts_v2()
    local env = os.getenv("VOXEL_TERRACES")
    env = env and env:match("^%s*(.-)%s*$") or ""
    local out, have = {}, {}
    if env == "none" then return out end
    if env == "all" then
      for _, members in gr.DRAWN:items() do
        local lo
        for lid in members:items() do if lo == nil or lid < lo then lo = lid end end
        out[#out + 1] = lo
      end
      table.sort(out)
      return out
    end
    if env ~= "" then
      for l in env:gmatch("[^,]+") do
        out[#out + 1] = l:sub(1, 7) == "LAYOUT_" and l or "LAYOUT_" .. l:upper()
      end
      return out
    end
    local groups = {}
    for _, l in ipairs(M.GROUPS) do groups[#groups + 1] = l end
    groups[#groups + 1] = "LAYOUT_BIRTH_ISLAND_EXTERIOR"
    for _, l in ipairs(groups) do out[#out + 1] = l; have[l] = true end
    local marked = {}
    if os.getenv("VOXEL_TERRACE_MARKS") ~= "0" then marked = M.marked_layouts() end
    for _, l in ipairs(marked) do
      if not have[l] then out[#out + 1] = l; have[l] = true end
    end
    local known = {}
    for _, e in ipairs(vb._layouts_json()) do
      known[e.id] = true
      if gr.is_cave(e.id) and not have[e.id] then out[#out + 1] = e.id; have[e.id] = true end
    end
    local kept = {}
    for _, l in ipairs(out) do if known[l] then kept[#kept + 1] = l end end
    return kept
  end

  function M.chosen_layouts()
    if S.v2 then return H.chosen_layouts_v2() end                            -- e3dsterr2
    local out, have = {}, {}
    for _, l in ipairs(M.GROUPS) do out[#out + 1] = l; have[l] = true end
    for _, l in ipairs(M.marked_layouts()) do
      if not have[l] then out[#out + 1] = l end
    end
    return out
  end

  function M.apply_file(path, layouts, quiet)
    local vrf = S.import("voxel_relief_fixes")
    local blob = S.tree:must(path)
    local relief = vrf.parse(blob)
    local reference = vrf.parse(blob)
    local done = {}
    local list = layouts or M.chosen_layouts()
    local topology                                                           -- e3dsterr2 (_serial_solves)
    for k, lid in ipairs(list) do
      if not done[lid] then
        if S.v2 and topology == nil then topology = M._topology() end        -- e3dsterr2
        local sol = M.solve(lid, reference, nil, topology)                   -- e3dsterr2 (+topology)
        for _, m in ipairs(sol.cells.members) do done[m[1]] = true end
        M.merge(sol, relief)
      end
      S:tick(k / #list)    -- progress (not in Python)
    end
    S.tree:write(path, vrf.pack(relief))
  end

  M._TC = H         -- (tests)
end
