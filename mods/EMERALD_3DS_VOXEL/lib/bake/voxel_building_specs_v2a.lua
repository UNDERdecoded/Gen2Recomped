-- e3ds6: voxel_building_specs.py at upstream 3410f93, part A's changes (py
-- 3410f93 lines 1-2992 against 3a1afea 1-2393). An installer, run by
-- voxel_building_specs.lua only when S.v2, after part A and before part B:
--
--   local V, S = ...
--   return function(M) ... end          -- M: voxel_building_specs' table
--
-- It adds the names 3410f93 adds and replaces the ones it changes (same
-- names on M, so later calls through M.* see the new ones). The shipping
-- (3a1afea) bake never loads this file: its outputs stay byte-identical.
-- flat_block's new `pilaster` keyword is in part A itself (absent = old).
-- Conventions as part A's header (CONVENTIONS.md [SPECS-A]): positionals in
-- Python's order, nil = default, then optionally one keyword table.

local V, S = ...
local py = V.require("bake/py")
local Image = V.require("bake/Image")

local floor = math.floor
local pi = math.pi
local cos = py.cos

return function(M)
  local vb = S.import("voxel_building")
  local args = M._args
  local Band, Proj, Tile, Strip, Prism = vb.Band, vb.Proj, vb.Tile, vb.Strip, vb.Prism
  local HipRoof, Volume, HeightSolid, Mound, Grown = vb.HipRoof, vb.Volume, vb.HeightSolid,
    vb.Mound, vb.Grown
  local PlanPrism, PlanPyramid, PlatePrism, Banded = vb.PlanPrism, vb.PlanPyramid, vb.PlatePrism,
    vb.Banded
  local ProjLathe, ProjDome = vb.ProjLathe, vb.ProjDome
  local own_bands, SHADE_ART = vb.own_bands, vb.SHADE_ART
  local rgb = Image.rgb
  M.Banded = Banded                     -- 3410f93 imports Banded too

  local function pmin(a, b) if b < a then return b end return a end
  local function pmax(a, b) if b > a then return b end return a end
  local function alpha(img, u, v) local _, _, _, a = img:get(u, v); return a end
  local function cat(...)
    local out = {}
    for k = 1, select("#", ...) do
      local t = select(k, ...)
      for i = 1, #t do out[#out + 1] = t[i] end
    end
    return out
  end
  local function rgbset(list)
    local s = {}
    for _, c in ipairs(list) do s[rgb(c[1], c[2], c[3])] = true end
    return s
  end
  local function grown_all(parts, H)
    local out = {}
    for i, p in ipairs(parts) do out[i] = Grown(p, 2 * H) end
    return out
  end
  local function box(x0, x1, z0, z1) return { { x0, z0 }, { x1, z0 }, { x1, z1 }, { x0, z1 } } end

  -- ── the Safari Zone's building ─────────────────────────────────────────
  function M.safari_canopy(z, v)
    local y1 = z + 3 - v
    return Prism("canopy", 24, 56, { { z, y1 - 4 }, { z + 3, y1 - 4 }, { z + 3, y1 }, { z, y1 } },
      { [1] = Proj(v, v + 4), [2] = Proj(v - 3, v) },
      { Band(y1 - 4, y1 + 1, Tile(24, v, 28, v + 4, nil, y1), z + 3) }, nil, nil, { 0, 3 })
  end

  function M.safari_gate()
    local parts = M.flat_block(80, 96, { { 2, 56 }, { 2, 10 }, nil }, { 56, 63 }, 63,
      { brick = { 4, 63, 8, 96 }, pilaster = { 0, 63, 4, 96 } })
    return cat(parts, { M.safari_canopy(96, 76) })
  end

  M.SAFARI_ROOF = { { 7, 40 }, { 7, 15 }, { 0, 7 } }

  function M.safari_wing(...)
    local o = args({ "x0", "x1", "brick", "rim", "west", "east" }, select("#", ...), ...)
    local west, east = o.west, o.east
    if west == nil then west = true end
    if east == nil then east = true end
    return M.flat_part("wing", o.x0, o.x1, 80, 0, M.SAFARI_ROOF, { 40, 47 }, 47, o.brick, o.rim,
      west, east)
  end

  function M.safari_south()
    return cat(M.safari_wing(0, 160, { 72, 47, 88, 80 }, { 72, 40, 88, 47 }, { east = false }),
      { M.safari_canopy(80, 60) })
  end

  function M.safari_southeast()
    local brick = Tile(8, 47, 16, 80, nil, 33)
    local fixed, rep, tail = M.SAFARI_ROOF[1], M.SAFARI_ROOF[2], M.SAFARI_ROOF[3]
    local wing = Prism("east_wing", 16, 96, { { 176, 0 }, { 176, 40 }, { 0, 40 }, { 0, 0 } },
      { [0] = Proj(), [1] = Strip({ fixed[1], 136 }, rep, nil, nil, nil, nil, tail), [2] = brick },
      { Band(0, 41, brick, 176) }, nil, nil, { 3 })
    return cat(M.safari_wing(0, 16, { 8, 47, 16, 80 }, { 8, 40, 16, 47 }, { west = false, east = false }),
      { wing })
  end

  -- ── Lilycove's beacon ─────────────────────────────────────────────────
  M.BEACON = { { 0, 6 }, { 2, 7 }, { 4, 7 }, { 6, 4.5 }, { 10, 4.5 }, { 12, 6.5 }, { 14, 8 },
    { 16, 7.5 }, { 18, 6 }, { 20, 4 }, { 22, 4 }, { 24, 2.5 }, { 26, 1 }, { 27, 0 } }
  M.BEACON_Z = 25

  -- ── the round bush; the Pokemon League ────────────────────────────────
  M.ROUND_BUSH_KEEP = { { 6, 1, 10, 2 }, { 4, 2, 12, 3 }, { 3, 3, 13, 4 }, { 2, 4, 14, 6 },
    { 1, 6, 14, 10 }, { 2, 10, 14, 12 }, { 3, 12, 13, 14 }, { 5, 14, 11, 15 } }

  function M.round_bush(...)
    local o = args({ "name", "x", "z" }, select("#", ...), ...)
    local name, x, z = o.name or "bush", o.x or 0.0, o.z or 0.0
    return { ProjDome(name, x + 7.5, z + 8.6, 7.6, 7.0, 8.0) }
  end

  M.LEAGUE_COLUMN = rgbset({ { 65, 74, 106 }, { 98, 98, 123 }, { 131, 131, 139 } })
  M.LEAGUE_COLUMNS = { { 51, 59, 100 }, { 64, 72, 106 }, { 104, 112, 106 }, { 117, 125, 100 } }
  do
    local s = {}
    for _, i in ipairs({ 0, 1, 2, 8, 9, 10 }) do
      for _, j in ipairs({ 6, 7 }) do s[py.key(i, j)] = { i, j } end
    end
    M.LEAGUE_BUSH_CELLS = s      -- a set of cells: {[py.key(i, j)] = {i, j}}
  end

  function M.league_canopy_foot(u)
    local d = u
    if u >= 88 then d = 175 - u end
    if d < 51 then return 70 elseif d < 59 then return 77 elseif d < 62 then return 76
    elseif d < 64 then return 77 elseif d < 76 then return 78 end
    return 79
  end

  -- cols: {[u] = v}
  function M.league_outline(cols, top, foot, x0, x1, step)
    step = step or 4
    local out = {}
    local xs = {}
    for x = x0, x1 - 1, step do xs[#xs + 1] = x end
    xs[#xs + 1] = x1
    for _, x in ipairs(xs) do
      local m = nil
      for u = x - step, x + step - 1 do
        local c = cols[u]
        if c ~= nil then
          if m == nil then m = c
          elseif top then m = pmin(m, c) else m = pmax(m, c) end
        end
      end
      out[#out + 1] = { x + 0.0, m + 0.0 }
    end
    return out
  end

  function M.pokemon_league(art)
    local W, H = art.size[1], art.size[2]
    for v = 0, H - 1 do
      for u = 0, W - 1 do
        if (u < 16 and v > 80 + u) or (u >= 160 and v > 80 + (175 - u)) then
          if v < 96 then art:put(u, v, 0, 0, 0, 0) end
        end
      end
    end
    local FACADE, COLUMN = M.LEAGUE_FACADE, M.LEAGUE_COLUMN
    local ctop, cfoot = {}, {}
    for u = 48, 127 do
      local first = nil
      for v = 47, 79 do
        if alpha(art, u, v) >= 128 and not FACADE[art:getrgb(u, v)] then first = v; break end
      end
      if first ~= nil then
        ctop[u] = first
        cfoot[u] = M.league_canopy_foot(u)
        if cfoot[u] <= 70 then
          local hit = nil
          for v = first, 79 do
            if FACADE[art:getrgb(u, v)] then hit = v; break end
          end
          if hit == nil then error("StopIteration (pokemon_league canopy foot)") end
          cfoot[u] = hit
        end
      end
    end

    local function column(u, v)
      for _, c in ipairs(M.LEAGUE_COLUMNS) do
        local a, b, f = c[1], c[2], c[3]
        if a <= u and u < b and M.league_canopy_foot(u) <= v and v < f then
          if v >= f - 2 and (u - a < 2 or b - u <= 2) then return false end
          return v < 94 or COLUMN[art:getrgb(u, v)] == true
        end
      end
      return false
    end

    local function own(u, v)
      if alpha(art, u, v) < 128 then return nil end
      if ctop[u] ~= nil and ctop[u] <= v and v < cfoot[u] then return "canopy" end
      if column(u, v) then return "column" end
      if v >= 94 and 47 <= u and u < 129 then return "dais" end
      return "block"
    end

    local tex = Mound.with_ring(art, {})
    local out = Image.new("RGBA", W, H * 7, { 0, 0, 0, 0 })
    out:paste(tex, { 0, 0 })
    local band = { facade = 3, canopy = 4, column = 5, dais = 6 }
    -- the facade's nearest pixel on its row: its (u, v) in art, or nil
    local function along(u, v)
      local side = 1
      if u >= 88 then side = -1 end
      for k = 0, 15 do
        for _, s_ in ipairs({ side, -side }) do
          if own(u + s_ * k, v) == "block" then return u + s_ * k, v end
        end
      end
      return nil
    end

    for v = 0, H - 1 do
      for u = 0, W - 1 do
        local o = own(u, v)
        if o == "canopy" or o == "column" or o == "dais" then
          out:put(u, v + band[o] * H, art:get(u, v))
        end
        local cu, cv = nil, nil
        if o == "block" then cu, cv = u, v end
        if o ~= nil and o ~= "block" and v < 96 and 16 <= u and u < 160 then
          if 59 <= u and u < 117 and 72 <= v and v < 80 then
            cu, cv = along(u, 80)
          elseif o == "column" and 76 <= v and v < 92 then
            cu, cv = along(u, v)
          else
            for _, s_ in ipairs({ -32, 32, -64, 64, -96, 96 }) do
              if cu == nil and 23 <= u + s_ and u + s_ < 151 and own(u + s_, v) == "block" then
                cu, cv = u + s_, v
              end
            end
          end
        end
        if cu ~= nil then
          out:put(u, v + band.facade * H, art:get(cu, cv))
        elseif o ~= nil and not (16 <= u and u < 160) then
          out:put(u, v + band.facade * H, art:get(u, v))
        end
      end
    end

    local function outline(name, top)
      local cols = {}
      for u = 0, W - 1 do
        local lo, hi = nil, nil
        for v = 0, H - 1 do
          if own(u, v) == name then
            if lo == nil then lo = v end
            hi = v
          end
        end
        if lo ~= nil then
          if top then cols[u] = lo else cols[u] = hi + 1 end
        end
      end
      return cols
    end

    local block = PlanPrism("league_block", { { 16, 24 }, { 160, 24 }, { 176, 40 }, { 176, 80 },
      { 160, 96 }, { 16, 96 }, { 0, 80 }, { 0, 40 } }, 0, 160, { 24, 40, 96 },
      { top = Tile(100, 20, 116, 30),
        repeat_up = { false, false, false, 48, 32, 48, false, false }, side_repeat = 32 })
    local parts = { Banded(block, band.facade * H, 2 * H) }
    local y0, y1 = 31.5, 46.5
    local top, foot = outline("canopy", true), outline("canopy", false)
    local back, front = {}, {}
    for _, p in ipairs(M.league_outline(top, true, 0, 48, 128)) do back[#back + 1] = { p[1], p[2] + y1 } end
    for _, p in ipairs(M.league_outline(foot, false, 0, 48, 128)) do front[#front + 1] = { p[1], p[2] + y0 } end
    local plan = {}
    for _, p in ipairs(front) do plan[#plan + 1] = p end
    for i = #back, 1, -1 do plan[#plan + 1] = back[i] end
    local canopy = PlanPrism("league_canopy", plan, y0, y1, { 72, 80, 78 })
    parts[#parts + 1] = Banded(canopy, band.canopy * H, 2 * H)
    for _, c in ipairs(M.LEAGUE_COLUMNS) do
      local a, b, f = c[1], c[2], c[3]
      local r, sq, yf = (b - a) / 2.0, 0.875, 2.5
      local cz = f + yf - r * sq / cos(pi / 12)
      parts[#parts + 1] = ProjLathe("league_column", (a + b) / 2.0, cz, { { yf, r }, { y0 + 0.5, r } },
        sq, nil, band.column * H)
    end
    local dfoot = outline("dais", false)
    local dplan = { { 47.0, 96.0 } }
    for _, p in ipairs(M.league_outline(dfoot, false, 0, 47, 129)) do dplan[#dplan + 1] = p end
    dplan[#dplan + 1] = { 129.0, 96.0 }
    local dais = PlanPrism("league_dais", dplan, 0, 3.5, { 80, 96, 116 })
    parts[#parts + 1] = Banded(dais, band.dais * H, 2 * H)
    return { parts, out, is_tuple = true }
  end

  M.DOME_BOXES = { { 24, 184, 24, 170, 216 }, { 40, 168, 48, 160, 200 }, { 80, 128, 30, 196, 224 } }
  M.DOME_KEEP = { { 0, 0, 208, 64 }, { 16, 64, 192, 80 }, { 8, 80, 200, 208 }, { 16, 208, 192, 224 } }
  M.PYRAMID_KEEP = { { 0, 0, 240, 32 }, { 16, 32, 224, 48 }, { 8, 48, 232, 160 }, { 16, 160, 224, 176 } }

  -- ── the Battle Frontier's halls and arches ────────────────────────────
  M.HALL_FRONT, M.HALL_HIGH = 80, 38
  M.HALL_VAULT = { { { 40, 38 }, { 72, 38 }, { 71, 39 }, { 70, 41 }, { 69, 42 }, { 67, 44 }, { 66, 45 },
    { 46, 45 }, { 44, 43 }, { 42, 41 } } }
  M.HALL_VAULT_PORCH = cat(M.HALL_VAULT, { { { 38, 38 }, { 74, 38 }, { 74, 40 }, { 38, 40 } } })
  M.HALL_KEEP = { { 38, 9, 74, 16 }, { 0, 16, 112, 80 } }

  function M.frontier_hall(...)
    local o = args({ "art", "gate", "vault" }, select("#", ...), ...)
    local art, gate, vault = o.art, o.gate or false, o.vault or M.HALL_VAULT
    local HF, HH = M.HALL_FRONT, M.HALL_HIGH
    local side = { 14, 20, HF }
    local back = HF - 26
    local crown = {}
    for i, poly in ipairs(vault) do crown[i] = PlatePrism("vault", poly, back, HF, { 40, 46, HF }) end
    if not gate then
      return { cat({ PlanPrism("hall", M.rounded_plan(56, (back + HF) / 2, 56, 13, { p = 12.0, n = 48 }),
        0, HH, side) }, crown), art, is_tuple = true }
    end
    local function wing(x0, x1) return { { x0, back }, { x1, back }, { x1, HF }, { x0, HF } } end
    local whole = M.rounded_plan(56, (back + HF) / 2, 56, 13, { p = 12.0, n = 48 })
    local function cut(clamp)
      local pts = {}
      for i, p in ipairs(whole) do pts[i] = clamp(p[1], p[2]) end
      local out = {}
      local n = #pts
      for k = 1, n do
        local q = pts[k]
        local prev = pts[k - 1] or pts[n]
        if not (q[1] == prev[1] and q[2] == prev[2]) then out[#out + 1] = q end
      end
      return out
    end
    return { cat({ PlanPrism("hall", cut(function(x, z) return { pmin(x, 40.0), z } end), 0, HH, side),
      PlanPrism("hall", cut(function(x, z) return { pmax(x, 72.0), z } end), 0, HH, side),
      PlanPrism("lintel", wing(40, 72), 24, HH, side) }, crown), art, is_tuple = true }
  end

  M.ARCH_FRONT, M.ARCH_DEPTH, M.ARCH_PILLAR = 80, 12, 44

  function M.frontier_arch(art)
    local AF = M.ARCH_FRONT
    local W = art.size[1]
    local side = { 2, 6, AF }
    local back = AF - M.ARCH_DEPTH
    local parts = {}
    for _, x0 in ipairs({ 0, W - 16 }) do
      parts[#parts + 1] = PlanPrism("pillar", { { x0, back }, { x0 + 16, back }, { x0 + 16, AF }, { x0, AF } },
        0, M.ARCH_PILLAR, side)
    end
    local band = {}
    for u = 8, W - 7, 2 do
      local rows = {}
      for _, x in ipairs({ u - 1, u }) do
        for v = 0, AF - 1 do
          if alpha(art, x, v) >= 128 then rows[#rows + 1] = v end
        end
      end
      local mn = rows[1]
      for _, v in ipairs(rows) do mn = pmin(mn, v) end
      local en = nil
      for _, v in ipairs(rows) do
        if v < mn + 40 then if en == nil then en = v else en = pmax(en, v) end end
      end
      band[u] = { back - mn, pmax(0, AF - en - 1) }
    end
    for u = 8, W - 9, 2 do
      local ta, ba = band[u][1], band[u][2]
      local tb, bb = band[u + 2][1], band[u + 2][2]
      parts[#parts + 1] = PlatePrism("arch", { { u, ba }, { u + 2, bb }, { u + 2, tb }, { u, ta } }, back,
        AF, side)
    end
    return parts
  end

  function M.battle_pyramid()
    local parts = {}
    for i = 0, 12 do
      parts[#parts + 1] = PlanPrism("tier", { { 8 + 8 * i, 56 + 4 * i }, { 232 - 8 * i, 56 + 4 * i },
        { 232 - 8 * i, 160 - 4 * i }, { 8 + 8 * i, 160 - 4 * i } }, 8 * i, 8 * i + 8,
        { 60, 76, 160 - 4 * i })
    end
    parts[#parts + 1] = PlanPrism("steps", { { 100, 160 }, { 140, 160 }, { 140, 176 }, { 100, 176 } },
      0, 4, { 104, 112, 176 })
    parts[#parts + 1] = PlanPrism("portico", { { 40, 140 }, { 200, 140 }, { 200, 160 }, { 40, 160 } },
      0, 20, { 60, 76, 160 })
    parts[#parts + 1] = PlanPrism("gate", { { 104, 120 }, { 136, 120 }, { 136, 160 }, { 104, 160 } },
      0, 40, { 60, 76, 160 })
    return parts
  end

  -- ── the Battle Pike ───────────────────────────────────────────────────
  M.PIKE_TAIL_ROWS = 74
  M.PIKE_TAIL_Z = 132

  function M.pike_tail(u, v)
    return v < 59 or (u >= 60 and v < M.PIKE_TAIL_ROWS)
  end

  function M.battle_pike_volume()
    local vol = Volume()
    vol:dome(40, 150, 32, 60, 86, { p = 3.0 })
    vol:dome(40, 176, 34, 32, 56, { p = 3.0 })
    for _, e in ipairs({ { 8, 104, 30 }, { 72, 104, 30 }, { 9, 128, 26 }, { 71, 128, 26 },
                         { 9, 152, 26 }, { 71, 152, 26 } }) do
      vol:dome(e[1], e[2], 9, 12, e[3])
    end
    return vol
  end

  local Blade = py.class("Blade")
  M.Blade = Blade
  function Blade:__init(name, u0, u1, z, y0, y1, voff)
    self.name, self.u0, self.u1, self.z, self.voff = name, u0, u1, z, voff
    self.y0, self.y1 = y0, y1
  end
  function Blade:emit(mesh)
    local z, o = self.z, self.voff
    local quad = { { self.u0, self.y0 }, { self.u1, self.y0 }, { self.u1, self.y1 }, { self.u0, self.y1 } }
    local front = {}
    for i, p in ipairs(quad) do front[i] = { p[1], p[2], z, p[1], z - p[2] + o } end
    mesh:poly(front, SHADE_ART, self.name .. ".card")
    local rev = {}
    for i = #front, 1, -1 do rev[#rev + 1] = front[i] end
    mesh:poly(rev, SHADE_ART, self.name .. ".card")
  end

  function M.battle_pike(art)
    local H, W = art.size[2], art.size[1]
    local tex = Mound.with_ring(art, {})
    local band
    tex, band = own_bands(tex, H, { { "body", function(u, v) return not M.pike_tail(u, v) end } })
    local TR = M.PIKE_TAIL_ROWS
    local th = tex.size[2]
    local out = Image.new("RGBA", W, th + TR, { 0, 0, 0, 0 })
    out:paste(tex, { 0, 0 })
    local cmin, cmax, top = nil, nil, nil
    for v = 0, TR - 1 do
      for u = 0, W - 1 do
        if alpha(art, u, v) >= 128 and M.pike_tail(u, v) then
          out:put(u, th + v, art:get(u, v))
          if cmin == nil then cmin, cmax, top = u, u, v
          else cmin = pmin(cmin, u); cmax = pmax(cmax, u); top = pmin(top, v) end
        end
      end
    end
    local body = HeightSolid("pike", out, H, M.battle_pike_volume(), { depth = { 0.0, 208.0 }, step = 2,
      mirror_z = 150.0, cell = 2, tol = 1, mask = M.pike_tail, band = band.body, side = { 30, 36, 112 } })
    local blade = Blade("pike_tail", cmin, cmax + 1, M.PIKE_TAIL_Z, M.PIKE_TAIL_Z - TR,
      M.PIKE_TAIL_Z - top, th)
    return { { body, blade }, out, is_tuple = true }
  end

  -- ── Sootopolis ────────────────────────────────────────────────────────
  local function clear_set(art, set)
    for v = 0, art.size[2] - 1 do
      for u = 0, art.size[1] - 1 do
        if alpha(art, u, v) >= 128 and set[art:getrgb(u, v)] then art:put(u, v, 0, 0, 0, 0) end
      end
    end
  end

  function M.clear_rock(art)
    clear_set(art, M.SOOTOPOLIS_ROCK)
    return art
  end

  M.SPIRE_PLAN = { { 13, 39 }, { 35, 39 }, { 44, 50 }, { 44, 65 }, { 37, 73 }, { 11, 73 }, { 4, 65 },
    { 4, 50 } }
  M.SPIRE_APEX = { 24, 48, 56 }

  function M.spire_parts(gate_side)
    local base
    if gate_side == nil then
      base = { PlanPrism("base", M.octagon(0, 48, 40, 79, 8), 0, 22, { 9, 16, 79 }) }
    else
      local side = gate_side
      local whole = { { 8, 40 }, { 40, 40 }, { 48, 48 }, { 48, 71 }, { 40, 79 }, { 40, 80 }, { 8, 80 },
        { 8, 79 }, { 0, 71 }, { 0, 48 } }
      local notched = {}
      for i = 1, 6 do notched[#notched + 1] = whole[i] end
      for _, p in ipairs({ { 32, 80 }, { 32, 76 }, { 16, 76 }, { 16, 80 } }) do notched[#notched + 1] = p end
      for i = 7, #whole do notched[#notched + 1] = whole[i] end
      base = { PlanPrism("base", notched, 0, 17, side, { open_top = true }),
        PlanPrism("lintel", whole, 17, 22, side),
        PlanPrism("step", { { 16, 76 }, { 32, 76 }, { 32, 80 }, { 16, 80 } }, 0, 1, side) }
    end
    return cat(base, { PlanPyramid("spire", M.SPIRE_PLAN, 22, M.SPIRE_APEX) })
  end

  function M.sootopolis_spire(art)
    local H = M.clear_rock(art).size[2]
    return { grown_all(M.spire_parts(), H), Mound.with_ring(art, {}), is_tuple = true }
  end

  M.SPIRE_WINDOW = { "LAYOUT_SOOTOPOLIS_CITY", 22, 1 }
  M.SOOTOPOLIS_GROUND = { 0x2D9, 0x2E1, 0x2E2, 0x2D3, 0x2DA }

  function M.sootopolis_spire_gate(art)
    local H = M.clear_rock(art).size[2]
    local lid, x, y = M.SPIRE_WINDOW[1], M.SPIRE_WINDOW[2], M.SPIRE_WINDOW[3]
    local layout = vb.LayoutArt(lid)
    local G = M.SOOTOPOLIS_GROUND
    local window = M.clear_rock(layout:building_art(x, y, 3, 5, layout:ground_tiles(G), nil,
      layout:ground_pixels(G)))
    local tex = Mound.with_ring(art, {})
    local out = Image.new("RGBA", tex.size[1], tex.size[2] + 24, { 0, 0, 0, 0 })
    out:paste(tex, { 0, 0 })
    out:paste(window:crop({ 9, 57, 16, 80 }), { 0, 3 * H })
    return { grown_all(M.spire_parts({ 0, 7, H + 23 }), H), out, is_tuple = true }
  end

  do
    local s = {}
    for _, m in ipairs({ 0x240, 0x241, 0x242, 0x246, 0x247, 0x25C, 0x26E, 0x26F, 0x254, 0x255, 0x25E,
                         0x25F, 0x256, 0x25D }) do s[m] = true end
    M.SOOTOPOLIS_WALL = s
  end

  M.CAVE_ORIGIN = { "LAYOUT_SOOTOPOLIS_CITY", 29, 15, 5, 4 }
  M.CAVE_ORIGIN_GROUND = { 0x071 }
  M.CRATER_ROCK = rgbset({ { 189, 148, 139 }, { 222, 180, 164 }, { 156, 115, 115 }, { 238, 213, 205 } })

  function M.cave_origin_art()
    local c = M.CAVE_ORIGIN
    local lid, x, y, w, h = c[1], c[2], c[3], c[4], c[5]
    local layout = vb.LayoutArt(lid)
    local ground = cat(M.CAVE_ORIGIN_GROUND, M.SOOTOPOLIS_GROUND)
    local art = M.clear_rock(layout:building_art(x, y, w, h, layout:ground_tiles(ground), nil,
      layout:ground_pixels(ground)))
    for v = 0, art.size[2] - 1 do
      for u = 0, art.size[1] - 1 do
        if (alpha(art, u, v) >= 128 and M.CRATER_ROCK[art:getrgb(u, v)])
           or (16 <= u and u < 64 and 9 <= v and v < 32) then
          art:put(u, v, 0, 0, 0, 0)
        end
      end
    end
    return art
  end

  -- the spec passes its own art; Python's cave_origin ignores it too
  function M.cave_origin(_art)
    local art = M.cave_origin_art()
    local H = art.size[2]
    local side = { 11, 15, 62 }
    local top, beam = 25, 18
    local parts = { PlanPrism("lintel", { { 9, 32 }, { 71, 32 }, { 71, 34 }, { 9, 34 } }, top, 32, side),
      PlanPrism("front", { { 9, 57 }, { 71, 57 }, { 71, 62 }, { 9, 62 } }, beam, top, side) }
    for _, e in ipairs({ { 9, 16 }, { 64, 71 } }) do
      local x0, x1 = e[1], e[2]
      parts[#parts + 1] = PlanPrism("beam", { { x0, 34 }, { x1, 34 }, { x1, 57 }, { x0, 57 } }, beam, top, side)
      parts[#parts + 1] = PlanPrism("leg", { { x0, 57 }, { x1, 57 }, { x1, 62 }, { x0, 62 } }, 0, beam, side)
    end
    return { grown_all(parts, H), Mound.with_ring(art, {}), is_tuple = true }
  end

  function M.flower_box(art)
    local H = art.size[2]
    local parts = { PlanPrism("box", { { 0, 8 }, { 16, 8 }, { 16, 32 }, { 0, 32 } }, 0, 8, { 2, 12, 32 }) }
    return { grown_all(parts, H), Mound.with_ring(art, {}), is_tuple = true }
  end

  function M.weather_institute(art)
    local W, H = art.size[1], art.size[2]
    local L = 56.0
    art = art:copy()
    local east = {}
    for v = 0, H - 1 do
      for u = floor(W / 2), W - 1 do
        if alpha(art, u, v) >= 128 then east[art:getrgb(u, v)] = true end
      end
    end
    for v = 0, H - 1 do
      for u = 0, floor(W / 2) - 1 do
        if alpha(art, u, v) >= 128 and not east[art:getrgb(u, v)] then
          art:put(u, v, art:get(W - 1 - u, v))
        end
      end
    end
    local tex = Mound.with_ring(art, {})
    local half = { { 128, 62 }, { 134, 64 }, { 138, 66 }, { 158, 70 }, { 164, 75 }, { 166, 79.5 },
      { 168, 83 }, { 168, 93 }, { 166, 95 }, { 164, 97.5 }, { 161, 100 }, { 151, 104 }, { 143, 104.5 },
      { 128, 112 } }
    local plan = {}
    for _, p in ipairs(half) do plan[#plan + 1] = p end
    for i = #half, 1, -1 do plan[#plan + 1] = { W - half[i][1], half[i][2] } end
    local domes = Volume()
    for _, m in ipairs({ function(x) return x end, function(x) return W - x end }) do
      domes:dome(m(139.5), 32.4, 19.5, 17.1, 8.0)
        :dome(m(144.5), 27.3, 13.5, 11.2, 11.2, { y0 = 6.0 })
        :dome(m(143.5), 44.9, 5.5, 4.6, 4.6, { y0 = 3.0 })
        :dome(m(157.0), 40.0, 6.0, 5.0, 5.0)
    end
    local roofish = {}
    local function on_domes(u, v)
      local k = v * 4096 + u
      local r = roofish[k]
      if r == nil then
        r = v < 52 and M.silhouette(domes, u, v, 64)
        roofish[k] = r
      end
      return r
    end
    local band
    tex, band = own_bands(tex, H, { { "domes", on_domes } })
    local function other(u, v) return alpha(art, u, v) >= 128 and not on_domes(u, v) end
    local parts = { PlanPrism("institute", plan, 0, L, { 122, 126, 119 }) }
    for _, a in ipairs({ 48, 72, 96, 120 }) do
      parts[#parts + 1] = PlanPrism("pillar", box(a, a + 8, 112, 120), 0, L, { a + 2, a + 6, 119 })
      parts[#parts + 1] = PlanPrism("post", box(a, a + 8, 60, 62), L, L + 3, { a + 2, a + 6, 119 },
        { top = Tile(a + 1, 4, a + 7, 6) })
    end
    parts[#parts + 1] = PlanPrism("steps", box(80, 96, 113, 120), 0, 1, { 82, 86, 119 })
    parts = grown_all(parts, H)
    parts[#parts + 1] = HeightSolid("radomes", tex, H, domes, { depth = { 0.0, 64.0 }, step = 1,
      mirror_z = 32.0, cell = 2, tol = 1, band = band.domes, lift = L, behind = other })
    return { parts, tex, is_tuple = true }
  end

  function M.sootopolis_posts(art)
    clear_set(art, M.CRATER_ROCK)
    local H = art.size[2]
    local parts = {}
    for _, z in ipairs({ 0, 16 }) do
      for _, x in ipairs({ 0, 8 }) do
        parts[#parts + 1] = PlanPrism("post", { { x, z + 8 }, { x + 8, z + 8 }, { x + 8, z + 16 }, { x, z + 16 } },
          0, 8, { x + 1, x + 7, z + 16 })
      end
    end
    return { grown_all(parts, H), Mound.with_ring(art, {}), is_tuple = true }
  end

  function M.sootopolis_flat_house(...)
    local o = args({ "art", "gate" }, select("#", ...), ...)
    local art = o.art
    local H = M.clear_rock(art).size[2]
    local parts
    if not o.gate then
      parts = { PlanPrism("house", { { 0, 33 }, { 48, 33 }, { 48, 64 }, { 0, 64 } }, 0, 33, { 8, 15, 64 }),
        PlanPrism("roof", { { 5, 42 }, { 43, 42 }, { 43, 62 }, { 5, 62 } }, 33, 37, { 8, 15, 64 }) }
    else
      parts = { PlanPrism("house", { { 0, 29 }, { 48, 29 }, { 48, 60 }, { 0, 60 } }, 0, 29, { 3, 6, 60 }),
        PlanPrism("roof", { { 5, 38 }, { 43, 38 }, { 43, 58 }, { 5, 58 } }, 29, 33, { 3, 6, 60 }),
        PlanPrism("frame", { { 9, 60 }, { 39, 60 }, { 39, 62 }, { 9, 62 } }, 0, 22, { 12, 15, 62 }),
        PlanPrism("bay", { { 16, 60 }, { 32, 60 }, { 32, 64 }, { 16, 64 } }, 0, 29, { 3, 6, 64 }),
        PlanPrism("plinth", { { 0, 60 }, { 48, 60 }, { 48, 64 }, { 0, 64 } }, 0, 1, { 3, 6, 64 }) }
    end
    return { grown_all(parts, H), Mound.with_ring(art, {}), is_tuple = true }
  end

  function M.sootopolis_gate_house(art)
    return M.sootopolis_flat_house(art, { gate = true })
  end

  -- ── Lilycove's motel (Littleroot's house, thatched) ───────────────────
  function M.lilycove_motel()
    local PITCH = M.PITCH
    local front_z, back_z = 80, 16
    local overhang = 2
    local thatch = { 18, 58 }
    local lower = HipRoof("roof_lo", 0, 96, front_z + overhang, back_z - overhang, front_z + overhang - 56,
      Strip({ 50, 56 }, nil, nil, thatch),
      Strip({ 46, 50 }, { 16, 24 }, nil, thatch),
      { 25, 31 }, { 16, 25 }, PITCH, 7, { 0, 96 }, Tile(2, 25, 10, 31), nil, { 2, 10 })
    local sp = lower:slope_point(4)
    local z_wall, y_base = sp[1], sp[2]
    local zf_hi = z_wall + overhang
    local y0_hi = zf_hi - 40
    local zb_hi = (lower.zf + lower.zb) - zf_hi
    local upper = HipRoof("roof_hi", 17, 80, zf_hi, zb_hi, y0_hi,
      Strip({ 35, 40 }, nil, nil, thatch),
      Strip({ 31, 35 }, { 16, 24 }, nil, thatch),
      { 9, 16 }, { 0, 9 }, PITCH, 6, { 17, 80 }, Tile(22, 9, 30, 16), nil, { 22, 62 })
    local storey_back = zb_hi + overhang
    local band = Tile(30, 40, 38, 46, nil, y0_hi)
    local storey = Prism("storey", 19, 78,
      { { z_wall, y_base - 2 }, { z_wall, y0_hi }, { storey_back, y0_hi }, { storey_back, y_base - 2 } },
      { [0] = Proj(40, 46), [2] = band },
      { Band(-64, 200, band, z_wall, band, band, storey_back) }, nil, nil, { 1, 3 })
    local wall_top = lower.y0
    local brick = Tile(56, 56, 64, 80, nil, wall_top - 2)
    local corner = Tile(3, 56, 9, 80, nil, wall_top - 2)
    local base = Prism("ground_floor", 2, 94,
      { { front_z, 0 }, { front_z, wall_top }, { back_z, wall_top }, { back_z, 0 } },
      { [0] = Proj(56, 80), [2] = brick },
      { Band(0, wall_top - 2, brick, front_z, corner, corner, back_z),
        Band(wall_top - 2, wall_top + 1, Tile(56, 56, 64, 57, nil, wall_top), front_z) },
      nil, nil, { 1, 3 })
    return { base, lower, storey, upper }
  end
end
