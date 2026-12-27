-- e3ds6: voxel_building_specs.py at upstream 3410f93, part B's changes (py
-- 3410f93 lines 2991-6503 against 3a1afea 2394-5129). An installer, run by
-- voxel_building_specs.lua only when S.v2, after part B and before part C:
--
--   local V, S = ...
--   return function(M) ... end
--
-- New names are added, changed ones replaced on M (part C reaches them
-- through M when it builds SPECS). piece()'s 3410f93 keywords are in part B
-- itself (gated on S.v2). Conventions as part B's header, plus:
--   * a "draw" table (cell -> metatile, Python a dict keyed (x, y)):
--     {[py.key(x, y)] = {x, y, metatile}} (as cell_ground; Python's order
--     is not kept - the generator only looks cells up)
--   * rect_pieces(prefix, runs, height, side, kw): kw may hold `whole` and
--     `per` (3410f93's two new keywords); they are taken out of it, the rest
--     goes to piece() as before
--   * piece `at` / `skip`: arrays of {x, y}; `when` {x, y, metatile};
--     `anim` {{path, path}, first tile}; `ribbon` {{za, ya}, {zb, yb}};
--     `posts` / `turn` {a, b}
--
-- STATE (e3ds7): the whole of part B's changes, through front_corners'
-- new tail (Fortree's owned cells, flat_art, the Celebi shrine, Ever
-- Grande's gates, lilycove_museum).                                  -- e3ds7
--   * FRONTIER_LOBBY_PIECES / FRONTIER_ROOMS are rebuilt here (part B's
--     tables hold its own functions, not M's at call time)          -- e3ds7
--   * SHRINE_ORANGE / SHRINE_BLUE: draw tables {[py.key(i, j)] = {i, j, mt}}
--   * FORTREE_OWNED(_DEEP): Python's lists, arrays of {i, j} in order -- e3ds7
--   * gate_art: Python's sets of RGBA tuples keyed rgb * 256 + alpha -- e3ds7

local V, S = ...
local py = V.require("bake/py")
local floor = math.floor

return function(M)
  local function cat(...)
    local out = {}
    for i = 1, select("#", ...) do
      local t = select(i, ...)
      for j = 1, #t do out[#out + 1] = t[j] end
    end
    return out
  end
  local function isin(v, t) for i = 1, #t do if t[i] == v then return true end end return false end
  local function draw(list)
    local d = {}
    for _, e in ipairs(list) do d[py.key(e[1], e[2])] = { e[1], e[2], e[3] } end
    return d
  end
  local function by_name(pieces, name)
    for _, pc in ipairs(pieces) do if pc.name == name then return pc end end
    error("v2b: no piece " .. name)
  end
  -- set keys of the named pieces (piece() only stores its keywords)
  local function patch(pieces, changes)
    for name, kv in pairs(changes) do
      local pc = by_name(pieces, name)
      for k, v in pairs(kv) do pc[k] = v end
    end
    return pieces
  end

  -- ── Petalburg's gym: sliding doors ─────────────────────────────────────
  M.PETALBURG_GYM_DOORS = { { 1, 104 }, { 7, 104 }, { 1, 78 }, { 7, 78 }, { 1, 91 }, { 7, 91 }, { 7, 39 },
    { 1, 52 }, { 7, 52 }, { 1, 65 }, { 7, 13 }, { 1, 26 } }
  M.PETALBURG_GYM_DOOR_FRAMES = 5
  M.PETALBURG_GYM_DOOR = 0x218
  M.PETALBURG_GYM_SIDE = { 16, 208, 48, 240 }

  M.petalburg_door = function(x, y, frame)
    return M.piece(string.format("wall_door_%d_%d_%d", x, y, frame),
      { { x * 16, y * 16, x * 16 + 16, y * 16 + 32 } }, 32,
      { foot = y * 16 + 32, side = M.PETALBURG_GYM_SIDE, when = { x, y, M.PETALBURG_GYM_DOOR + frame } })
  end

  M.petalburg_door_draw = function(frame)
    local l = {}
    for _, d in ipairs(M.PETALBURG_GYM_DOORS) do
      local x, y = d[1], d[2]
      l[#l + 1] = { x, y, M.PETALBURG_GYM_DOOR + frame }
      l[#l + 1] = { x, y + 1, M.PETALBURG_GYM_DOOR + 8 + frame }
    end
    return draw(l)
  end

  M.petalburg_gym = function()
    local side = M.PETALBURG_GYM_SIDE
    local out = {}
    for room = 0, 8 do
      local y = room * 13 * 16
      local doors = {}
      for _, d in ipairs(M.PETALBURG_GYM_DOORS) do
        if d[2] * 16 == y then doors[#doors + 1] = d[1] end
      end
      table.sort(doors)
      local rects, x = {}, 0
      for _, d in ipairs(doors) do
        if d * 16 > x then rects[#rects + 1] = { x, y, d * 16, y + 32 } end
        x = d * 16 + 16
      end
      rects[#rects + 1] = { x, y, 144, y + 32 }
      for _, d in ipairs(doors) do out[#out + 1] = M.petalburg_door(d, floor(y / 16), 0) end
      out[#out + 1] = M.piece(string.format("wall_%d", room), rects, 32, { fill = 16, foot = y + 32, side = side })
      local bottom = (room * 13 + 8) * 16
      local function beside(cx)
        local l = {}
        for cy = floor(y / 16), floor(bottom / 16) - 1 do l[#l + 1] = { cx, cy } end
        return l
      end
      out[#out + 1] = M.piece(string.format("side_w%d", room), {}, 32,
        { side = side, walls = { { { 0, bottom }, { 0, y + 32 } } }, skip = beside(0) })
      out[#out + 1] = M.piece(string.format("side_e%d", room), {}, 32,
        { side = side, walls = { { { 144, y + 32 }, { 144, bottom } } }, skip = beside(8) })
    end
    return out
  end

  M.petalburg_gym_doors = function(frame)
    local out = {}
    for _, d in ipairs(M.PETALBURG_GYM_DOORS) do out[#out + 1] = M.petalburg_door(d[1], d[2], frame) end
    return out
  end

  -- ── Dewford's gym ──────────────────────────────────────────────────────
  M.DEWFORD_GYM_BLOCKS = nil
  M.DEWFORD_GYM_RUNS = { { 1, 6, 9 }, { 1, 12, 14 }, { 1, 18, 27 }, { 2, 7, 8 }, { 2, 19, 20 }, { 2, 23, 27 },
    { 3, 7, 9 }, { 3, 11, 15 }, { 3, 17, 21 }, { 3, 24, 27 }, { 4, 7, 9 }, { 4, 11, 15 }, { 4, 17, 21 },
    { 4, 26, 27 }, { 5, 7, 13 }, { 5, 17, 21 }, { 6, 6, 13 }, { 6, 15, 21 }, { 7, 0, 4 }, { 7, 6, 7 },
    { 7, 9, 12 }, { 7, 15, 21 }, { 7, 26, 27 }, { 8, 0, 4 }, { 8, 6, 7 }, { 8, 9, 12 }, { 8, 15, 17 },
    { 8, 23, 27 }, { 9, 0, 4 }, { 9, 6, 7 }, { 9, 15, 20 }, { 9, 23, 27 }, { 10, 0, 2 }, { 10, 6, 7 },
    { 10, 9, 13 }, { 10, 16, 20 }, { 10, 23, 27 }, { 11, 0, 3 }, { 11, 6, 7 }, { 11, 9, 13 }, { 11, 23, 27 },
    { 12, 0, 4 }, { 12, 16, 18 }, { 12, 26, 27 }, { 13, 0, 5 }, { 13, 9, 18 }, { 13, 20, 21 }, { 13, 23, 27 },
    { 14, 0, 5 }, { 14, 7, 11 }, { 14, 13, 17 }, { 14, 20, 21 }, { 14, 23, 27 }, { 15, 0, 2 }, { 15, 7, 11 },
    { 15, 13, 17 }, { 15, 20, 21 }, { 15, 23, 27 }, { 16, 0, 8 }, { 16, 19, 27 } }
  M.DEWFORD_GYM_FLOOR = { "737352" }

  M.dewford_gym = function()
    local side = { 128, 424, 144, 448 }
    local out = {
      M.piece("shelf_w", { { 16, 32, 32, 64 } }, 24, { against = 48, side = { 19, 41, 29, 47 } }),
      M.piece("shelf_e", { { 96, 32, 112, 64 } }, 24, { against = 48, side = { 99, 41, 109, 47 } }),
      M.piece("block_alcove", { { 16, 0, 112, 48 } }, 24, { side = side }),
    }
    for _, r in ipairs(M.run_rects(M.DEWFORD_GYM_RUNS)) do
      local x0, y0, x1, y1 = r[1], r[2], r[3], r[4]
      local top = 0
      if y0 ~= 0 then top = y0 - 8 end
      local h = y1 - y0 - 4
      if not (h < 24) then h = 24 end              -- min(24, y1 - y0 - 4)
      out[#out + 1] = M.piece(string.format("block_%d_%d", floor(x0 / 16), floor(y0 / 16)),
        { { x0, top, x1, y1 } }, h, { side = side, solid = true })
    end
    for _, x in ipairs({ 0, 17 }) do
      for _, yy in ipairs({ { 0, 10 }, { 10, 19 }, { 19, 28 } }) do
        local y0, y1 = yy[1], yy[2]
        local back, top = nil, nil
        if y0 ~= 0 then back = y0 * 16; top = { x * 16, y0 * 16, x * 16 + 16, y0 * 16 + 24 } end
        out[#out + 1] = M.piece(string.format("block_edge_%d_%d", x, y0),
          { { x * 16, y0 * 16, x * 16 + 16, y1 * 16 } }, 24,
          { side = side, solid = true, back = back, top = top })
      end
    end
    return out
  end

  -- ── pieces whose keywords changed ──────────────────────────────────────
  do
    local old = M.rustboro_gym
    M.rustboro_gym = function()
      return patch(old(), { statue_w_ball = { found = true }, statue_e_ball = { found = true } })
    end
  end

  M.MUSEUM_2F_FRAME = 0x258
  M.MUSEUM_2F_PAINTING = 0x25A
  M.MUSEUM_2F_STANDS = { { 1, 4, 4 }, { 9, 4, 2 }, { 17, 4, 1 }, { 5, 8, 0 }, { 13, 8, 3 } }

  M.museum_2f_stand = function(x, y, frame)
    local x0, y0 = x * 16, y * 16 + 8
    return M.piece(string.format("stand_%d_%d", x, y), { { x0, y0, x0 + 64, y0 + 48 } }, 35,
      { solid = true, side = { x0 + 4, y0 + 18, x0 + 16, y0 + 23 }, when = { x + 1, y + 2, frame } })
  end

  do
    local l = {}
    for _, s in ipairs(M.MUSEUM_2F_STANDS) do
      local x, y, n = s[1], s[2], s[3]
      l[#l + 1] = { x + 1, y + 2, M.MUSEUM_2F_PAINTING + 2 * n }
      l[#l + 1] = { x + 2, y + 2, M.MUSEUM_2F_PAINTING + 2 * n + 1 }
    end
    M.MUSEUM_2F_PAINTINGS_DRAW = draw(l)
  end

  M.museum_2f_paintings = function()
    local out = {}
    for _, s in ipairs(M.MUSEUM_2F_STANDS) do
      out[#out + 1] = M.museum_2f_stand(s[1], s[2], M.MUSEUM_2F_PAINTING + 2 * s[3])
    end
    return out
  end

  do
    local old = M.museum_2f
    M.museum_2f = function()
      local stands = {}
      for _, s in ipairs(M.MUSEUM_2F_STANDS) do stands[#stands + 1] = M.museum_2f_stand(s[1], s[2], M.MUSEUM_2F_FRAME) end
      return cat(stands, old())
    end
  end

  do
    local old = M.trainer_fan_club
    M.trainer_fan_club = function()
      return patch(old(), { partition_w = { solid = true }, partition_e = { solid = true }, wall = { solid = true } })
    end
  end

  do
    local old = M.day_care
    M.day_care = function()
      return patch(old(), {
        fence = { shape = { { 105, 128, 192, 144 } } },
        gatepost = { shape = { { 96, 112, 105, 144 } }, height = 28, leave = cat(M.DAY_CARE_FLOOR, M.DAY_CARE_GRASS) },
      })
    end
  end

  do
    local old = M.devon_corp_1f
    M.devon_corp_1f = function()
      local t = {}
      for _, n in ipairs({ "wall_rww", "wall_rwe", "wall_rew", "wall_ree", "wall_rw", "wall_re", "wall_w",
                           "wall_c", "wall_e" }) do t[n] = { solid = true } end
      return patch(old(), t)
    end
  end

  do
    local old = M.tent_lobby
    M.tent_lobby = function()
      return patch(old(), { wall_cw = { solid = true }, wall_ce = { solid = true }, wall = { solid = true } })
    end
  end

  do
    local old = M.slateport_fan_club
    M.slateport_fan_club = function()
      return patch(old(), {
        plant_sw = { shape = { { 0, 147, 16, 176 } }, height = 29 },
        plant_se = { shape = { { 208, 147, 224, 176 } }, height = 29 },
        table = { shape = { { 80, 98, 144, 131 } }, height = 12 },
      })
    end
  end

  M.herb_shop = function()
    local reg = M.piece("register", { { 82, 25, 95, 39 } }, 8, { base = 7, solid = true })
    reg.alone = true
    return cat({ reg,
      M.piece("counter", { { 0, 44, 96, 63 }, { 80, 28, 96, 44 } }, 7, { leave = M.MINT_SHOP_FLOOR,
        plan = { { 0, 52 }, { 80, 52 }, { 80, 35 }, { 96, 35 }, { 96, 63 }, { 0, 63 } } }),
    }, M.room_shell(176, 128))
  end

  do
    local old = M.safari_rest_house
    M.safari_rest_house = function()
      return patch(old(), { table = { shape = { { 50, 79, 78, 112 } } } })
    end
  end

  do
    local old = M.institute_1f
    M.institute_1f = function()
      local t = old()
      for i, pc in ipairs(t) do
        if pc.name == "machine" then
          table.remove(t, i)
          table.insert(t, i, M.piece("bed_head", { { 5, 32, 27, 42 } }, 10, { card = true, leave = M.INSTITUTE_FLOOR }))
          table.insert(t, i, M.piece("bed", { { 4, 42, 28, 64 } }, 6, { leave = M.INSTITUTE_FLOOR, back = 42,
            solid = true, side = { 10, 48, 16, 54 } }))
          return t
        end
      end
      error("v2b: institute_1f machine")
    end
  end

  do
    local old = M.institute_2f
    M.institute_2f = function()
      return patch(old(), { partition_n = { solid = true }, partition_s = { solid = true } })
    end
  end

  M.bike_shop = function()
    local fl = M.BIKE_FLOOR
    local side = { 144, 4, 160, 32 }
    local stand_e = M.piece("stand_e", { { 160, 60, 192, 88 } }, 23, { leave = fl })
    local bikes = {}
    for k, y in ipairs({ 40, 56, 72, 88, 104, 120 }) do
      bikes[#bikes + 1] = M.piece(string.format("bike_w%d", k - 1), { { 0, y, 26, y + 16 } }, 16, { card = true, leave = fl })
    end
    for k, yy in ipairs({ { 88, 104 }, { 104, 120 }, { 120, 144 } }) do
      local y0, y1 = yy[1], yy[2]
      bikes[#bikes + 1] = M.piece(string.format("bike_e%d", k - 1), { { 162, y0, 192, y1 } }, y1 - y0,
        { card = true, leave = fl })
    end
    return cat({ stand_e }, bikes, {
      M.piece("printer", { { 32, 26, 48, 38 } }, 8, { base = 10, leave = M.BIKE_WALL }),
      M.piece("counter", { { 32, 38, 48, 69 }, { 48, 46, 80, 69 } }, 10, { leave = fl, plan = { { 32, 48 }, { 48, 48 },
        { 48, 56 }, { 79, 56 }, { 79, 57 }, { 80, 57 }, { 80, 69 }, { 32, 69 } } }),
      M.piece("box", { { 80, 46, 96, 63 } }, 7, { leave = fl }),
      M.piece("stand_w", { { 96, 60, 128, 88 } }, 23, { leave = fl }),
      M.piece("desk_w", { { 112, 20, 144, 41 } }, 9, { leave = cat(fl, M.BIKE_WALL), solid = true, against = 32 }),
      M.piece("desk_e", { { 160, 20, 192, 41 } }, 9, { leave = cat(fl, M.BIKE_WALL), solid = true, against = 32 }),
      M.piece("shelf", { { 0, 11, 32, 46 } }, 25, { leave = fl, against = 32, side = { 4, 12, 28, 19 } }),
      M.piece("partition", { { 96, 4, 104, 60 } }, 28, { fill = 16, foot = 88, side = side, against = 32,
        walls = { { { 96, 32 }, { 96, 88 } }, { { 104, 88 }, { 104, 32 } } } }),
    }, M.room_shell(192, 144, nil, side, 4))
  end

  do
    local old = M.mystery_events_house_1f
    M.mystery_events_house_1f = function()
      local backs = {}
      for _, e in ipairs({ { "nw", 98, 64 }, { "sw", 98, 80 }, { "ne", 154, 64 }, { "se", 154, 80 } }) do
        local n, x, y = e[1], e[2], e[3]
        backs[#backs + 1] = M.piece(string.format("chair_%s_back", n), { { x, y, x + 4, y + 16 } }, 9,
          { leave = M.EVENTS_FLOOR, solid = true })
      end
      return cat(backs, old())
    end
  end

  -- ── the Elite Four's rooms ─────────────────────────────────────────────
  local E4_DOOR_TOP, E4_DOOR_BOTTOM = 0x206, 0x20E
  do
    local l = {}
    for _, x in ipairs({ 5, 6, 7 }) do l[#l + 1] = { x, 12, E4_DOOR_TOP } end
    for _, x in ipairs({ 5, 6, 7 }) do l[#l + 1] = { x, 13, E4_DOOR_BOTTOM } end
    M.E4_DOOR_DRAW = draw(l)
  end
  local E4_LAMP_ON, E4_LAMP_OFF = 0x20D, 0x2DE
  M._E4_LAMP_ON, M._E4_LAMP_OFF = E4_LAMP_ON, E4_LAMP_OFF     -- Python module privates (part C reads them)
  M.E4_LAMP_ON, M.E4_LAMP_OFF = E4_LAMP_ON, E4_LAMP_OFF       -- e3ds7: SPECS names them so
  M._E4_DOOR_TOP, M._E4_DOOR_BOTTOM = E4_DOOR_TOP, E4_DOOR_BOTTOM
  do
    local l = {}
    for _, x in ipairs({ 0, 2, 4, 9, 11 }) do l[#l + 1] = { x, 2, 734 } end
    for _, x in ipairs({ 1, 3, 8, 10, 12 }) do l[#l + 1] = { x, 2, 733 } end
    l[#l + 1] = { 6, 1, 836 }
    l[#l + 1] = { 6, 2, 837 }
    M.E4_ADVANCE_DRAW = draw(l)
  end

  M.e4_back_wall = function(lamp)
    return M.piece("wall", { { 0, 0, 208, 48 } }, 32, { fill = 16, foot = 48, side = M.E4_WALL_SIDE, solid = true,
      when = { 0, 2, lamp } })
  end

  M.e4_entrance_door = function()
    return M.piece("wall_front_door", { { 80, 172, 128, 224 } }, 32, { fill = 16, foot = 224, side = M.E4_WALL_SIDE,
      solid = true, when = { 6, 12, E4_DOOR_TOP } })
  end

  M.elite_four_room = function(fl, door_open)
    local side = M.E4_WALL_SIDE
    return {
      M.piece("wall_front_lintel", { { 80, 172, 128, 192 } }, 8, { base = 24, side = side, solid = true,
        when = { 6, 12, door_open } }),
      M.piece("pillar_w", { { 0, 68, 26, 147 } }, 69, { leave = fl }),
      M.piece("pillar_e", { { 182, 68, 208, 147 } }, 69, { leave = fl }),
      M.e4_back_wall(E4_LAMP_ON),
      M.piece("wall_front_w", { { 0, 172, 80, 224 } }, 32, { fill = 16, foot = 224, side = side, solid = true }),
      M.piece("wall_front_e", { { 128, 172, 208, 224 } }, 32, { fill = 16, foot = 224, side = side, solid = true }),
      M.piece("side_w", {}, 32, { side = side, walls = { { { 0, 204 }, { 0, 48 } } } }),
      M.piece("side_e", {}, 32, { side = side, walls = { { { 208, 48 }, { 208, 204 } } } }),
    }
  end

  -- ── Mauville's gym: the beams and the coils ────────────────────────────
  M.MAUVILLE_GYM_FLOOR = { "f6f6ac", "cdcd83", "f6e641", "ffff10", "b4b483", "dec541" }
  M.MAUVILLE_GYM_COILS = { { 0, 10 }, { 6, 13 }, { 9, 10 }, { 3, 7 }, { 3, 6 }, { 6, 6 }, { 3, 5 }, { 6, 5 } }
  M.MAUVILLE_GYM_POLE_TOP = { 0x251, 0x250 }
  M.MAUVILLE_GYM_BEAM_TILES = { 512 + 144, 512 + 159 }
  M.MAUVILLE_GYM_GATES = { { "data/tilesets/secondary/mauville_gym/anim/electric_gates/0.4bpp",
    "data/tilesets/secondary/mauville_gym/anim/electric_gates/1.4bpp" }, 512 + 144 }
  local MAUVILLE_GYM_GREEN_H, MAUVILLE_GYM_RED_H = 0x220, 0x222
  local MAUVILLE_GYM_GREEN_V, MAUVILLE_GYM_RED_V = 0x248, 0x249
  M.MAUVILLE_GYM_ALT = draw({ { 3, 11, 0x241 }, { 3, 12, 0x249 }, { 3, 13, 0x250 }, { 4, 10, 0x222 },
    { 5, 10, 0x223 }, { 4, 11, 0x22A }, { 5, 11, 0x22B }, { 7, 10, 0x222 }, { 8, 10, 0x223 }, { 7, 11, 0x22A },
    { 8, 11, 0x22B }, { 4, 13, 0x230 }, { 5, 13, 0x231 }, { 4, 14, 0x238 }, { 5, 14, 0x239 }, { 1, 10, 0x230 },
    { 2, 10, 0x231 }, { 1, 11, 0x238 }, { 2, 11, 0x239 }, { 6, 8, 0x242 }, { 6, 9, 0x21A }, { 6, 10, 0x251 },
    { 4, 6, 0x230 }, { 5, 6, 0x231 }, { 4, 7, 0x238 }, { 5, 7, 0x239 } })

  M.mauville_beam = function(x, y, lit)
    return M.piece(string.format("beam_%d_%d", x, y), { { x * 16, y * 16, x * 16 + 32, y * 16 + 32 } }, 16,
      { card = true, tiles = M.MAUVILLE_GYM_BEAM_TILES, anim = M.MAUVILLE_GYM_GATES, when = { x, y, lit } })
  end

  M.mauville_beam_down = function(x, y, lit)
    local za, zb = y * 16 + 16, y * 16 + 57
    return M.piece(string.format("beam_%d_%d", x, y), { { x * 16, y * 16, x * 16 + 16, y * 16 + 32 } }, 1,
      { tiles = M.MAUVILLE_GYM_BEAM_TILES, anim = M.MAUVILLE_GYM_GATES, when = { x, y + 1, lit },
        ribbon = { { za, za - y * 16 }, { zb, zb - y * 16 - 32 } }, skip = { { x, y } } })
  end

  M.mauville_coil = function(x, y, head)
    local when = nil
    if head then when = { x, y, head } end
    return M.piece(string.format("coil_%d_%d", x, y), { { x * 16, y * 16 + 3, x * 16 + 16, y * 16 + 32 } }, 22,
      { round = "lathe", leave = M.MAUVILLE_GYM_FLOOR, when = when })
  end

  M.mauville_gym = function()
    local side = M.MAUVILLE_GYM_SIDE
    local cx, cy = M.MAUVILLE_GYM_COILS[1][1], M.MAUVILLE_GYM_COILS[1][2]
    local copies = {}
    for i = 2, #M.MAUVILLE_GYM_COILS do copies[#copies + 1] = M.MAUVILLE_GYM_COILS[i] end
    return {
      M.mauville_beam(4, 13, MAUVILLE_GYM_GREEN_H),
      M.mauville_beam(1, 10, MAUVILLE_GYM_GREEN_H),
      M.mauville_beam(4, 6, MAUVILLE_GYM_GREEN_H),
      M.mauville_beam_down(6, 8, MAUVILLE_GYM_GREEN_V),
      M.piece("coil", { { cx * 16, cy * 16 + 3, cx * 16 + 16, cy * 16 + 32 } }, 22,
        { round = "lathe", leave = M.MAUVILLE_GYM_FLOOR, at = copies }),
      M.mauville_coil(3, 10),
      M.mauville_coil(6, 10, M.MAUVILLE_GYM_POLE_TOP[2]),
      M.mauville_coil(3, 13, M.MAUVILLE_GYM_POLE_TOP[1]),
      M.piece("block_w", { { 0, 0, 48, 144 } }, 24, { side = side, solid = true }),
      M.piece("block_e", { { 112, 0, 160, 128 } }, 24, { side = side, solid = true }),
      M.piece("block_se", { { 112, 200, 160, 240 } }, 24, { side = side, solid = true }),
      M.piece("block_hall_w", { { 0, 272, 32, 336 } }, 24, { side = side, flat = true,
        walls = { { { 32, 336 }, { 32, 272 } } } }),
      M.piece("block_hall_e", { { 128, 272, 160, 336 } }, 24, { side = side, flat = true,
        walls = { { { 128, 272 }, { 128, 336 } } } }),
      M.piece("wall", { { 48, 0, 112, 31 } }, 31, { fill = 16, foot = 31, side = side }),
      M.piece("side_w", {}, 24, { side = side, walls = { { { 0, 272 }, { 0, 144 } } }, skip = { { 0, 15 } } }),
      M.piece("side_e", {}, 24, { side = side, walls = { { { 160, 128 }, { 160, 272 } } } }),
    }
  end

  M.mauville_gym_alt = function()
    return { M.mauville_beam(4, 10, MAUVILLE_GYM_RED_H), M.mauville_beam(7, 10, MAUVILLE_GYM_RED_H),
      M.mauville_beam_down(3, 11, MAUVILLE_GYM_RED_V), M.mauville_coil(6, 10, M.MAUVILLE_GYM_POLE_TOP[1]),
      M.mauville_coil(3, 13, M.MAUVILLE_GYM_POLE_TOP[2]), M.mauville_coil(6, 7) }
  end

  -- ── Lavaridge's gym ────────────────────────────────────────────────────
  M.LAVARIDGE_GYM_SIDE = { 16, 8, 32, 24 }
  M.LAVARIDGE_GYM_1F_RUNS = { { 0, 0, 1 }, { 0, 7, 8 }, { 1, 0, 1 }, { 1, 7, 8 }, { 2, 0, 1 }, { 2, 7, 8 },
    { 3, 0, 1 }, { 3, 7, 8 }, { 4, 0, 1 }, { 4, 7, 16 }, { 5, 0, 1 }, { 5, 7, 8 }, { 6, 0, 8 }, { 7, 0, 1 },
    { 7, 7, 18 }, { 8, 0, 1 }, { 8, 7, 8 }, { 9, 0, 1 }, { 9, 7, 8 }, { 10, 0, 1 }, { 10, 7, 13 }, { 11, 0, 8 },
    { 12, 0, 1 }, { 12, 7, 8 }, { 13, 0, 1 }, { 13, 7, 8 }, { 14, 0, 1 }, { 14, 7, 8 }, { 15, 0, 1 },
    { 15, 7, 8 }, { 16, 0, 13 } }
  M.LAVARIDGE_GYM_B1F_RUNS = { { 0, 0, 1 }, { 0, 4, 5 }, { 1, 0, 1 }, { 1, 4, 5 }, { 2, 0, 1 }, { 2, 4, 5 },
    { 3, 0, 1 }, { 3, 4, 5 }, { 4, 0, 2 }, { 4, 4, 15 }, { 5, 0, 1 }, { 5, 4, 5 }, { 6, 0, 1 }, { 6, 4, 5 },
    { 7, 0, 1 }, { 7, 4, 15 }, { 8, 0, 1 }, { 8, 4, 5 }, { 9, 0, 1 }, { 9, 4, 18 }, { 10, 0, 2 }, { 10, 4, 5 },
    { 11, 0, 1 }, { 11, 4, 5 }, { 12, 0, 1 }, { 12, 4, 5 }, { 13, 0, 1 }, { 13, 4, 16 }, { 14, 0, 1 },
    { 14, 4, 5 }, { 15, 0, 1 }, { 15, 4, 5 }, { 16, 0, 1 }, { 16, 4, 5 } }
  M.LAVARIDGE_GYM_1F_SIDES = { { { { 0, 304 }, { 0, 32 } }, {} }, { { { 272, 224 }, { 272, 304 } }, { { 16, 14 }, { 16, 15 } } } }
  M.LAVARIDGE_GYM_B1F_SIDES = { { { { 0, 304 }, { 0, 32 } }, {} }, { { { 272, 32 }, { 272, 304 } }, {} } }
  M.LAVARIDGE_GYM_1F_CURBS = { { 11, 16, 13 }, { 5, 7, 15 } }
  M.LAVARIDGE_GYM_B1F_CURBS = { { 0, 4, 12 }, { 5, 7, 11 }, { 10, 13, 10 }, { 14, 17, 10 }, { 10, 13, 15 } }
  M.LAVARIDGE_GYM_FLOOR = { "a47b62", "c59c7b", "e6c594", "835a4a", "624a41" }

  M.lavaridge_gym = function(runs, curbs, sides)
    local side = M.LAVARIDGE_GYM_SIDE
    local out = {}
    for _, c in ipairs(curbs) do
      local x0, x1, y = c[1], c[2], c[3]
      out[#out + 1] = M.piece(string.format("block_curb_%d_%d", x0, y), { { x0 * 16, y * 16 + 8, x1 * 16, y * 16 + 16 } },
        7, { leave = M.LAVARIDGE_GYM_FLOOR })
    end
    out = cat(out, M.rect_pieces("block", runs, 16, function() return side end, { solid = true }))
    for n, s in ipairs(sides) do
      out[#out + 1] = M.piece(string.format("side_%d", n - 1), {}, 16, { side = side, walls = { s[1] }, skip = s[2] })
    end
    return out
  end

  -- rect_pieces(prefix, runs, height, side, kw): kw.whole / kw.per are
  -- 3410f93's `whole` / `per` keywords (taken out of the piece keywords)
  M.rect_pieces = function(prefix, runs, height, side, kw)
    local whole, per = false, nil
    local base = {}
    if kw then
      for key, v in pairs(kw) do
        if key == "whole" then whole = v elseif key == "per" then per = v else base[key] = v end
      end
    end
    local out = {}
    for _, r in ipairs(M.run_rects(runs)) do
      local x0, y0, x1, y1 = r[1], r[2], r[3], r[4]
      local opts = {}
      for key, v in pairs(base) do opts[key] = v end
      if per then for key, v in pairs(per(x0, y0, x1, y1)) do opts[key] = v end end
      local h = opts.height
      opts.height = nil
      if h == nil then h = height end
      if not whole then
        local m = y1 - y0 - 4
        if m < h then h = m end                     -- min(h, y1 - y0 - 4)
      end
      if side then opts.side = side(x0, y0, x1, y1) end
      out[#out + 1] = M.piece(string.format("%s_%d_%d", prefix, floor(x0 / 16), floor(y0 / 16)),
        { { x0, y0, x1, y1 } }, h, opts)
    end
    return out
  end

  do
    local old_islands_gym = M.mossdeep_gym
    M.mossdeep_gym = function()
      -- the old body, with the walls' new `side` and the sofa's `stand`
      local saved = M.rect_pieces
      M.rect_pieces = function(prefix, runs, height, side, kw)
        if prefix:sub(1, 6) == "walls_" and side == nil then
          side = function(x0, y0, x1, y1) return { x0 + 4, y1 - 16, x0 + 10, y1 - 10 } end
        end
        return saved(prefix, runs, height, side, kw)
      end
      local ok, t = pcall(old_islands_gym)
      M.rect_pieces = saved
      if not ok then error(t, 0) end
      return patch(t, { sofa = { stand = true } })
    end
  end

  -- ── Fortree's gym ──────────────────────────────────────────────────────
  M.FORTREE_GYM_TREES, M.FORTREE_GYM_TREE_SIDES = nil, nil
  M.FORTREE_GYM_COLUMNS_A = { { 0, 24 }, { 1, 11 }, { 1, 12 }, { 1, 15 }, { 1, 16 }, { 1, 17 }, { 1, 18 }, { 1, 19 },
    { 1, 20 }, { 1, 21 }, { 1, 22 }, { 1, 23 }, { 1, 24 }, { 2, 9 }, { 2, 10 }, { 2, 11 }, { 2, 12 }, { 2, 15 },
    { 2, 16 }, { 2, 22 }, { 2, 23 }, { 2, 24 }, { 3, 7 }, { 3, 9 }, { 3, 10 }, { 3, 13 }, { 3, 14 }, { 3, 15 },
    { 3, 16 }, { 3, 23 }, { 3, 24 }, { 4, 6 }, { 4, 7 }, { 4, 9 }, { 4, 10 }, { 4, 13 }, { 4, 24 }, { 5, 10 },
    { 5, 11 }, { 5, 12 }, { 5, 13 }, { 5, 14 }, { 5, 15 }, { 5, 21 }, { 5, 24 }, { 6, 2 }, { 6, 3 }, { 6, 5 },
    { 6, 6 }, { 6, 12 }, { 6, 13 }, { 6, 14 }, { 6, 15 }, { 6, 20 }, { 6, 21 }, { 6, 24 }, { 7, 2 }, { 7, 3 },
    { 7, 5 }, { 7, 6 }, { 7, 11 }, { 7, 20 }, { 7, 24 }, { 8, 2 }, { 8, 3 }, { 8, 5 }, { 8, 6 }, { 8, 7 }, { 8, 8 },
    { 8, 11 }, { 8, 20 }, { 8, 23 }, { 8, 24 }, { 9, 2 }, { 9, 3 }, { 9, 5 }, { 9, 6 }, { 9, 7 }, { 9, 20 },
    { 9, 23 }, { 9, 24 }, { 10, 2 }, { 10, 5 }, { 10, 6 }, { 10, 7 }, { 10, 8 }, { 10, 11 }, { 10, 12 },
    { 10, 13 }, { 10, 14 }, { 10, 15 }, { 10, 16 }, { 10, 17 }, { 10, 18 }, { 10, 19 }, { 10, 20 }, { 10, 21 },
    { 10, 23 }, { 10, 24 }, { 11, 5 }, { 11, 6 }, { 11, 7 }, { 11, 10 }, { 11, 13 }, { 11, 16 }, { 11, 19 },
    { 11, 20 }, { 11, 23 }, { 11, 24 }, { 12, 5 }, { 12, 6 }, { 12, 7 }, { 12, 8 }, { 12, 9 }, { 12, 10 },
    { 12, 11 }, { 12, 12 }, { 12, 13 }, { 12, 14 }, { 12, 15 }, { 12, 16 }, { 12, 17 }, { 12, 18 }, { 12, 19 },
    { 12, 20 }, { 12, 23 }, { 12, 24 }, { 13, 24 }, { 14, 24 }, { 17, 24 }, { 19, 24 } }
  M.FORTREE_GYM_COLUMNS_B = { { 0, 3 }, { 0, 4 }, { 0, 5 }, { 0, 6 }, { 0, 7 }, { 0, 8 }, { 0, 9 }, { 0, 10 },
    { 0, 11 }, { 0, 12 }, { 0, 13 }, { 0, 14 }, { 0, 15 }, { 0, 16 }, { 0, 17 }, { 0, 18 }, { 0, 19 }, { 0, 20 },
    { 0, 21 }, { 0, 22 }, { 0, 23 }, { 1, 2 }, { 1, 3 }, { 1, 4 }, { 1, 5 }, { 1, 14 }, { 2, 14 }, { 3, 12 },
    { 4, 12 }, { 6, 11 }, { 11, 9 }, { 11, 12 }, { 11, 15 }, { 11, 18 }, { 18, 3 }, { 18, 4 }, { 18, 5 },
    { 18, 6 }, { 18, 7 }, { 18, 8 }, { 18, 9 }, { 18, 10 }, { 18, 11 }, { 18, 12 }, { 18, 13 }, { 18, 14 },
    { 18, 15 }, { 18, 16 }, { 18, 17 }, { 18, 18 }, { 18, 19 }, { 18, 20 }, { 18, 21 }, { 18, 22 }, { 18, 23 },
    { 18, 24 }, { 19, 4 }, { 19, 5 }, { 19, 6 }, { 19, 7 }, { 19, 8 }, { 19, 9 }, { 19, 10 }, { 19, 11 },
    { 19, 12 }, { 19, 13 }, { 19, 14 }, { 19, 15 }, { 19, 16 }, { 19, 17 }, { 19, 18 }, { 19, 19 }, { 19, 20 },
    { 19, 21 }, { 19, 22 }, { 19, 23 } }
  M.FORTREE_GYM_SMALL = { { 3, 3, 7 }, { 3, 18, 18 }, { 5, 19, 21 }, { 6, 17, 17 }, { 6, 19, 21 }, { 7, 19, 20 },
    { 8, 13, 13 }, { 8, 17, 20 }, { 9, 15, 20 } }

  M.fortree_gym = function()
    local fl = cat(M.FORTREE_GYM_FLOOR, { "7b839c" })
    local function columns(name, cells, ref, height)
      local top = -height
      local rx, ry = ref[1], ref[2]
      -- sorted(set(cells) - {ref}): distinct cells, tuples in order
      local seen, rest = {}, {}
      for _, c in ipairs(cells) do
        local k = py.key(c[1], c[2])
        if not seen[k] and not (c[1] == rx and c[2] == ry) then seen[k] = true; rest[#rest + 1] = c end
      end
      table.sort(rest, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end return a[2] < b[2] end)
      local at = {}
      for i, c in ipairs(rest) do at[i] = { c[1], c[2] + floor(top / 16) } end
      return M.piece(name, { { rx * 16, ry * 16 + top, rx * 16 + 16, ry * 16 + 16 } }, height,
        { round = "lathe", squash = 1.0, turn = { 8, 1 }, leave = fl, variants = true, at = at })
    end
    local out = { columns("column", M.FORTREE_GYM_COLUMNS_A, { 7, 11 }, 6),
      columns("column_tall", M.FORTREE_GYM_COLUMNS_B, { 18, 24 }, 14) }
    for _, s in ipairs(M.FORTREE_GYM_SMALL) do
      local x, y0, y1 = s[1], s[2], s[3]
      out[#out + 1] = M.piece(string.format("small_%d_%d", x, y0), { { x * 16, y0 * 16, x * 16 + 16, y1 * 16 + 16 } }, 5,
        { round = "lathe", posts = { 8, 8 }, turn = { 6, 1 }, leave = fl })
    end
    local rails = {}
    for _, y in ipairs({ 6, 12, 17 }) do
      rails[#rails + 1] = M.piece(string.format("rail_%d", y), { { 208, y * 16, 288, y * 16 + 16 } }, 4, { leave = fl, solid = true })
    end
    return cat(out, rails, {
      M.piece("wall", { { 0, 0, 320, 32 } }, 32, { fill = 16, foot = 32, side = { 32, 0, 48, 32 } }),
    })
  end

  -- ── Sootopolis's gym: the ice's tiers ──────────────────────────────────
  M.SOOTOPOLIS_GYM_1F_TIERS = { 4, 10, 15, 20 }
  M.SOOTOPOLIS_GYM_B1F_TIERS = { 10, 15, 20 }

  M.tier_tops = function(tiers)
    return function(x0, y0, x1, y1)
      local out = {}
      if isin(floor(y0 / 16), tiers) and y1 - y0 > 16 then
        local skip = {}
        for x = floor(x0 / 16), floor(x1 / 16) - 1 do skip[#skip + 1] = { x, floor(y0 / 16) } end
        out.skip = skip
      end
      if isin(floor(y1 / 16) - 1, tiers) and y1 - y0 > 16 then out.height = 32 end
      return out
    end
  end

  M.cut_runs = function(runs, rows)
    local sr = {}
    for i, r in ipairs(rows) do sr[i] = r end
    table.sort(sr)
    local out = {}
    for _, run in ipairs(runs) do
      local x, y0, y1 = run[1], run[2], run[3]
      for _, r in ipairs(sr) do
        if y0 < r and r < y1 then
          out[#out + 1] = { x, y0, r - 1 }
          y0 = r
        end
      end
      out[#out + 1] = { x, y0, y1 }
    end
    return out
  end

  M.sootopolis_gym_1f = function()
    local ice = M.SOOTOPOLIS_GYM_ICE
    local walls = M.rect_pieces("walls", M.cut_runs(cat(unpack(M.SOOTOPOLIS_GYM_1F_WALLS)), M.SOOTOPOLIS_GYM_1F_TIERS),
      16, nil, { leave = ice, whole = true, per = M.tier_tops(M.SOOTOPOLIS_GYM_1F_TIERS) })
    local rocks = {}
    for _, c in ipairs(M.SOOTOPOLIS_GYM_ROCKS) do
      rocks[#rocks + 1] = M.piece(string.format("rock_%d_%d", c[1], c[2]), M.cells_rects({ c }), 10, { leave = ice })
    end
    return cat(walls, rocks)
  end

  M.sootopolis_gym_b1f = function()
    return M.rect_pieces("wall", M.cut_runs(cat(unpack(M.SOOTOPOLIS_GYM_B1F_WALLS)), M.SOOTOPOLIS_GYM_B1F_TIERS), 16,
      function() return "cell" end,
      { leave = { "acdee6", "d5eeee", "ffffff", "000000" }, solid = true, whole = true,
        per = M.tier_tops(M.SOOTOPOLIS_GYM_B1F_TIERS) })
  end

  -- ── e3ds7: the Battle Frontier's lobbies (py 5924-6046) ────────────────
  M.frontier_factory_lobby = function()                                     -- e3ds7
    local function divider(name, r)
      return M.piece(name, { r }, 10, { solid = true, side = { r[1] + 5, 80, r[1] + 11, 96 } })
    end
    local function counter(name, r)
      return M.piece(name, { r }, 10, { solid = true, side = { r[1] + 6, 121, r[1] + 14, 126 } })
    end
    return {
      divider("divider_2", { 32, 72, 48, 100 }),
      M.piece("terminal_2", { { 32, 100, 48, 128 } }, 18),
      counter("counter_3", { 48, 108, 64, 128 }),
      counter("counter_5", { 80, 108, 112, 128 }),
      divider("divider_7", { 112, 72, 128, 128 }),
      divider("divider_11", { 176, 72, 192, 128 }),
      counter("counter_12", { 192, 108, 224, 128 }),
      counter("counter_15", { 240, 108, 256, 128 }),
      divider("divider_16", { 256, 72, 272, 100 }),
      M.piece("terminal_16", { { 256, 100, 272, 128 } }, 18),
      M.piece("bin_15", { { 240, 166, 256, 192 } }, 16),
      M.piece("bin_17", { { 272, 166, 288, 192 } }, 16),
    }
  end

  M.frontier_palace_lobby = function()                                      -- e3ds7
    local out = {}
    local F = M.PALACE_FLOOR
    for _, sd in ipairs({ { "w", 0 }, { "e", 224 } }) do
      local side, dx = sd[1], sd[2]
      out[#out + 1] = M.piece("terminal_" .. side, { { 32 + dx, 108, 48 + dx, 136 } }, 28, { card = true, leave = F })
      out[#out + 1] = M.piece(string.format("table_%s1", side),
        { { 32 + dx, 80, 56 + dx, 108 }, { 48 + dx, 108, 56 + dx, 118 } }, 6, { leave = F })
      out[#out + 1] = M.piece(string.format("table_%s2", side), { { 56 + dx, 96, 80 + dx, 118 } }, 6, { leave = F })
      out[#out + 1] = M.piece(string.format("table_%s3", side), { { 96 + dx, 96, 120 + dx, 118 } }, 6, { leave = F })
      out[#out + 1] = M.piece(string.format("table_%s4", side), { { 120 + dx, 80, 144 + dx, 118 } }, 6, { leave = F })
    end
    return out
  end

  M.PIKE_ROOM_FLOOR = { "e6737b", "b45241", "ff9ca4" }                      -- e3ds7
  M.PIKE_PILLAR_TURN = { round = "lathe", squash = 1.0, turn = { 10, 5 } }  -- e3ds7

  -- dict(PIKE_PILLAR_TURN, **more) merged into a piece's keywords
  local function with_turn(kw, more)                                        -- e3ds7
    for k, v in pairs(M.PIKE_PILLAR_TURN) do kw[k] = v end
    if more then for k, v in pairs(more) do kw[k] = v end end
    return kw
  end

  M.frontier_pike_lobby = function()                                        -- e3ds7
    local cells = { { 3, 4 }, { 7, 4 }, { 4, 5 }, { 6, 5 }, { 1, 7 }, { 9, 7 }, { 0, 8 }, { 3, 8 }, { 7, 8 },
      { 10, 8 }, { 1, 10 }, { 9, 10 }, { 3, 12 }, { 7, 12 } }
    local out = { M.piece("terminal", { { 128, 44, 144, 72 } }, 28,
      { card = true, leave = cat(M.PIKE_CURTAIN, M.PIKE_FLOOR) }) }
    for _, c in ipairs(cells) do
      local x, y = c[1], c[2]
      local more = nil
      if (x == 4 and y == 5) or (x == 6 and y == 5) then more = { squash = 0.8 } end
      out[#out + 1] = M.piece(string.format("pillar_%d_%d", x, y),
        { { x * 16, y * 16 - 15, x * 16 + 16, y * 16 + 16 } }, 21,
        with_turn({ leave = cat(M.PIKE_CURTAIN, { M.PIKE_FLOOR[2] }) }, more))
    end
    return out
  end

  M.frontier_pyramid_lobby = function()                                     -- e3ds7
    local terminal = M.piece("terminal", { { 80, 188, 96, 216 } }, 28,
      { card = true, leave = { "313183", "5a527b", "8b7b7b", "b49c7b" } })
    terminal.alone = true      -- dict(piece(...), alone=True): a fresh table anyway
    return {
      terminal,
      M.piece("pillar_w", { { 32, 0, 48, 104 } }, 80),
      M.piece("pillar_e", { { 192, 0, 208, 104 } }, 80),
      M.piece("brazier_w", { { 64, 72, 80, 96 } }, 20),
      M.piece("brazier_e", { { 160, 72, 176, 96 } }, 20),
    }
  end

  M.FRONTIER_LOBBY_PIECES = {                                               -- e3ds7
    arena = M.frontier_arena_lobby,
    dome = M.frontier_dome_lobby,
    factory = M.frontier_factory_lobby,
    palace = M.frontier_palace_lobby,
    pike = M.frontier_pike_lobby,
    pyramid = M.frontier_pyramid_lobby,
    tower = M.frontier_tower_lobby,
  }

  -- ── e3ds7: the battle rooms (py 6055-6245) ─────────────────────────────
  M.pike_pillar = function(x, y)                                            -- e3ds7
    return M.piece(string.format("pillar_%d_%d", x, y), { { x * 16, y * 16 - 15, x * 16 + 16, y * 16 + 16 } }, 21,
      with_turn({ leave = cat(M.PIKE_CURTAIN, M.PIKE_ROOM_FLOOR) }))
  end

  M.TOWER_BATTLE_FLOOR = { "a4834a", "d5b46a", "ffffac" }                   -- e3ds7

  M.tower_lamp = function(x, y)                                             -- e3ds7
    local x0, y0 = x * 16, y * 16
    return M.piece(string.format("lamp_%d_%d", x, y),
      { { x0 + 4, y0 - 8, x0 + 12, y0 - 2 }, { x0 + 2, y0 - 2, x0 + 14, y0 }, { x0, y0, x0 + 16, y0 + 16 } }, 16,
      { leave = M.TOWER_BATTLE_FLOOR, round = "lathe", squash = 1.0, turn = { 12, 4 } })
  end

  M.tower_battle_room = function()                                          -- e3ds7
    local out = {}
    for _, c in ipairs({ { 0, 2 }, { 9, 2 }, { 0, 8 }, { 9, 8 } }) do out[#out + 1] = M.tower_lamp(c[1], c[2]) end
    return cat(out, M.room_shell(160, 144, 32))
  end

  M.factory_pre_battle_room = function()                                    -- e3ds7
    local racks = { { { 48, 160, 80, 200 }, "w1" }, { { 80, 160, 112, 184 }, "w2" },
      { { 144, 128, 176, 184 }, "e1" }, { { 176, 144, 208, 200 }, "e2" } }
    local out = {}
    for _, rn in ipairs(racks) do
      local r, n = rn[1], rn[2]
      out[#out + 1] = M.piece("rack_" .. n, { r }, r[4] - r[2] - 1)
    end
    return cat(out, {
      M.piece("table_w", { { 1, 161, 31, 192 } }, 9),
      M.piece("table_e", { { 241, 161, 271, 192 } }, 9),
      M.piece("files_w", { { 23, 112, 38, 127 } }, 14, { base = 9 }),
      M.piece("desk_w", { { 0, 112, 39, 144 } }, 9),
      M.piece("consoles_w", { { 39, 112, 72, 143 } }, 25),
      M.piece("consoles_e", { { 224, 112, 256, 144 } }, 26, { solid = true, side = { 228, 127, 252, 128 } }),
      M.piece("console_e", { { 256, 112, 272, 143 } }, 25),
      M.piece("consoles_alcove_w", { { 16, 72, 64, 104 } }, 26, { solid = true, side = { 18, 78, 30, 79 } }),
      M.piece("desk_alcove_e", { { 208, 72, 248, 104 } }, 9, { against = 96 }),
    }, M.room_shell(272, 224, 96))
  end

  M.factory_battle_room = function()                                        -- e3ds7
    local side = { 64, 0, 80, 40 }
    local fl = { "d5d5c5", "acac8b", "ffffff" }
    return {
      M.piece("wall", { { 16, 0, 192, 40 } }, 40, { fill = 16, foot = 40, side = side }),
      M.piece("wall_corner_w", { { 0, 0, 16, 57 } }, 40,
        { plan = { { 0, 40 }, { 16, 40 }, { 16, 41 }, { 0, 57 } }, side = side, leave = fl }),
      M.piece("wall_corner_e", { { 192, 0, 208, 57 } }, 40,
        { plan = { { 192, 40 }, { 208, 40 }, { 208, 57 }, { 192, 41 } }, side = side, leave = fl }),
      M.piece("side_w", {}, 40, { side = side, walls = { { { 0, 192 }, { 0, 57 } } } }),
      M.piece("side_e", {}, 40, { side = side, walls = { { { 208, 57 }, { 208, 192 } } } }),
    }
  end

  M.ARENA_TATAMI = { "d5b46a", "decd83", "eee6a4" }                         -- e3ds7

  M.arena_corridor = function()                                             -- e3ds7
    local side = { 64, 0, 80, 48 }
    local shoji = { 112, 128, 128, 192 }
    local plants = {}
    for _, c in ipairs({ { 0, 3 }, { 17, 3 }, { 0, 13 }, { 17, 13 } }) do
      local x, y = c[1], c[2]
      plants[#plants + 1] = M.piece(string.format("plant_%d_%d", x, y), { { x * 16, y * 16, x * 16 + 16, y * 16 + 16 } },
        16, { card = true, leave = M.ARENA_TATAMI })
    end
    return cat(plants, {
      M.piece("wall_w", { { 0, 0, 96, 48 } }, 48, { fill = 16, foot = 48, side = side }),
      M.piece("wall_e", { { 192, 0, 288, 48 } }, 48, { fill = 16, foot = 48, side = side }),
      M.piece("block", { { 48, 128, 240, 192 } }, 64, { fill = 16, foot = 192, side = shoji }),
      M.piece("block_sides", {}, 64, { side = shoji, walls = { { { 96, 48 }, { 96, 80 } }, { { 48, 80 }, { 48, 192 } },
        { { 192, 80 }, { 192, 48 } }, { { 240, 192 }, { 240, 80 } } } }),
      M.piece("side_w", {}, 48, { side = side, walls = { { { 0, 224 }, { 0, 48 } } } }),
      M.piece("side_e", {}, 48, { side = side, walls = { { { 288, 48 }, { 288, 224 } } } }),
    })
  end

  -- FRONTIER_ROOMS rebuilt: rows as part B's; the factory rooms are now
  -- functions, the rest unchanged (pike_pillar et al. read through M)
  do                                                                        -- e3ds7
    local function shell(w, h, foot) return function() return M.room_shell(w, h, foot) end end
    M.FRONTIER_ROOMS = {
      { "frontier_tower_corridor", "LAYOUT_BATTLE_FRONTIER_BATTLE_TOWER_CORRIDOR", 0x229, shell(272, 80, 32) },
      { "frontier_tower_multi_corridor", "LAYOUT_BATTLE_FRONTIER_BATTLE_TOWER_MULTI_CORRIDOR", 0x229,
        shell(272, 80, 32) },
      { "frontier_tower_battle_room", "LAYOUT_BATTLE_FRONTIER_BATTLE_TOWER_BATTLE_ROOM", 0x23a,
        M.tower_battle_room },
      { "battle_elevator", "LAYOUT_BATTLE_ELEVATOR", 0x265, shell(80, 112, 48) },
      { "frontier_tower_multi_partner_room", "LAYOUT_BATTLE_FRONTIER_BATTLE_TOWER_MULTI_PARTNER_ROOM",
        0x200, shell(336, 240, 32) },
      { "frontier_dome_corridor", "LAYOUT_BATTLE_FRONTIER_BATTLE_DOME_CORRIDOR", 0x341, shell(768, 112, 64) },
      { "frontier_dome_pre_battle_room", "LAYOUT_BATTLE_FRONTIER_BATTLE_DOME_PRE_BATTLE_ROOM", 0x346,
        M.dome_pre_battle_room },
      { "frontier_dome_battle_room", "LAYOUT_BATTLE_FRONTIER_BATTLE_DOME_BATTLE_ROOM", 0x309,
        M.dome_battle_room },
      { "frontier_palace_corridor", "LAYOUT_BATTLE_FRONTIER_BATTLE_PALACE_CORRIDOR", 0x201,
        shell(272, 224, 64) },
      { "frontier_palace_battle_room", "LAYOUT_BATTLE_FRONTIER_BATTLE_PALACE_BATTLE_ROOM", 0x206,
        shell(240, 160, 48) },
      { "frontier_factory_pre_battle_room", "LAYOUT_BATTLE_FRONTIER_BATTLE_FACTORY_PRE_BATTLE_ROOM",
        0x202, M.factory_pre_battle_room },
      { "frontier_factory_battle_room", "LAYOUT_BATTLE_FRONTIER_BATTLE_FACTORY_BATTLE_ROOM", 0x2f1,
        M.factory_battle_room },
      { "frontier_pike_corridor", "LAYOUT_BATTLE_FRONTIER_BATTLE_PIKE_CORRIDOR", 0x2c1,
        function() return cat({ M.pike_pillar(3, 4), M.pike_pillar(9, 4) }, M.room_shell(224, 128, 64)) end },
      { "frontier_pike_three_path_room", "LAYOUT_BATTLE_FRONTIER_BATTLE_PIKE_THREE_PATH_ROOM", 0x2c1,
        function() return cat(M.pike_three_path_room(), M.room_shell(208, 176, 64)) end },
      { "frontier_pike_room_normal", "LAYOUT_BATTLE_FRONTIER_BATTLE_PIKE_ROOM_NORMAL", 0x2c1,
        shell(144, 128, 64) },
      { "frontier_pike_room_final", "LAYOUT_BATTLE_FRONTIER_BATTLE_PIKE_ROOM_FINAL", 0x340,
        function()
          local out = {}
          for _, c in ipairs({ { 0, 4 }, { 4, 4 }, { 0, 7 }, { 4, 7 } }) do
            local pc = {}
            for k, v in pairs(M.pike_pillar(c[1], c[2])) do pc[k] = v end
            pc.name = string.format("edge_pillar_%d_%d", c[1], c[2])
            out[#out + 1] = pc
          end
          return cat(out, M.room_shell(80, 128, 64))
        end,
        { shade = { 0x341 } } },
      { "frontier_pike_room_wild_mons", "LAYOUT_BATTLE_FRONTIER_BATTLE_PIKE_ROOM_WILD_MONS", 0x2c1,
        function() return cat(M.pike_wild_mons_room(), M.room_shell(144, 320, 64)) end,
        { shade = { 0x2da, 0x2d9 } } },
      { "frontier_arena_corridor", "LAYOUT_BATTLE_FRONTIER_BATTLE_ARENA_CORRIDOR", 0x201, M.arena_corridor },
      { "frontier_arena_battle_room", "LAYOUT_BATTLE_FRONTIER_BATTLE_ARENA_BATTLE_ROOM", 0x202,
        shell(256, 176, 48) },
    }
  end

  -- ── e3ds7: front_corners' new tail (py 6254-6501) ──────────────────────
  M.FORTREE_GROUND = { M.GRASS, 0x22A, 0x244, 0x237, 0x261, 0x253 }         -- e3ds7
  local function fortree_owned(rows)
    local out = {}
    for j = 0, rows - 1 do
      for i = 0, 4 do
        if not ((i == 0 and j == 0) or (i == 4 and j == 0)) then out[#out + 1] = { i, j } end
      end
    end
    out[#out + 1] = { 2, rows }
    return out
  end
  M.FORTREE_OWNED = fortree_owned(5)                                        -- e3ds7
  M.FORTREE_OWNED_DEEP = fortree_owned(6)                                   -- e3ds7

  M.flat_art = function(make)                                               -- e3ds7
    return function(art)
      local tex = M.Mound.with_ring(art, {})
      local out = {}
      for i, p in ipairs(make(art)) do out[i] = M.Grown(p, 2 * art.size[2]) end
      return { out, tex, is_tuple = true }
    end
  end

  M.SHRINE_ORANGE = draw({ { 0, 0, 0x2A8 }, { 1, 0, 0x2A9 }, { 0, 1, 0x2AA }, { 1, 1, 0x2AB }, { 0, 2, 0x2AC },
    { 1, 2, 0x2AD } })                                                      -- e3ds7
  M.SHRINE_BLUE = draw({ { 0, 0, 0x2AE }, { 1, 0, 0x2AF }, { 0, 1, 0x2B0 }, { 1, 1, 0x2B1 }, { 0, 2, 0x2B2 },
    { 1, 2, 0x2B3 } })                                                      -- e3ds7

  M.celebi_shrine = function()                                              -- e3ds7
    local Strip, Tile = M.Strip, M.Tile
    local back = M.HipRoof("roof_back", 2, 30, 36, 20, 15,
      Strip({ 30, 31 }, nil, nil, { 3, 9 }),
      Strip({ 22, 30 }, { 22, 26 }, nil, { 3, 9 }),
      { 22, 22 }, { 22, 22 }, 38, 2, { 2, 30 }, Tile(3, 22, 9, 30), false)
    return {
      M.PlanPrism("platform", { { 2, 20 }, { 30, 20 }, { 30, 46 }, { 2, 46 } }, 0, 10, { 4, 8, 46 },
        { top = Tile(4, 40, 9, 42) }),
      M.PlanPrism("lip", { { 7, 46 }, { 25, 46 }, { 25, 47 }, { 7, 47 } }, 0, 1, { 8, 12, 47 }),
      M.PlanPrism("walls", { { 3, 22 }, { 29, 22 }, { 29, 46 }, { 3, 46 } }, 10, 15, { 4, 8, 46 }),
      back,
      M.SectionPrism("roof_low", { { 46, 15 }, { 46, 16 }, { 41, 20 }, { 36, 15 } }, 2, 30, { 8, 12, 46 }),
      M.SectionPrism("roof_high", { { 41, 20 }, { 38.5, 22.5 }, { 33.5, 17.5 }, { 33.5, 15 }, { 36, 15 } }, 5, 27,
        { 8, 12, 40 }),
      M.PlatePrism("gable", { { 11, 15 }, { 21, 15 }, { 21, 22.5 }, { 16, 27.5 }, { 11, 22.5 } }, 30, 38.5,
        { 14, 18, 40 }),
    }
  end

  M.SHRINE_EXACT = { { 2, 36, 30, 48 }, { 3, 31, 29, 36 }, { 2, 21, 30, 31 }, { 5, 16, 27, 21 },
    { 15, 12, 17, 13 }, { 14, 13, 18, 14 }, { 13, 14, 19, 15 }, { 12, 15, 20, 16 } } -- e3ds7

  M.ever_grande_shrine = function(cells)                                    -- e3ds7
    local layout = M.LayoutArt("LAYOUT_EVER_GRANDE_CITY")
    local blocks = {}
    for i = 1, #layout.blocks do blocks[i] = layout.blocks[i] end
    layout.blocks = blocks
    for _, e in pairs(cells) do
      local i, j, mt = e[1], e[2], e[3]
      local k = (16 + j) * layout.w + 10 + i
      local v = blocks[k + 1]
      blocks[k + 1] = (v - v % 0x400) + mt          -- (v & ~0x3FF) | mt, mt < 0x400
    end
    return layout
  end

  local GATE_FRONT, GATE_PILLAR, GATE_TOP, GATE_DEPTH = 80, 34, 44, 14     -- e3ds7
  M.GATE_FRONT, M.GATE_PILLAR, M.GATE_TOP, M.GATE_DEPTH = GATE_FRONT, GATE_PILLAR, GATE_TOP, GATE_DEPTH
  M.GATE_FOOT = 79
  M.GATE_SLOTS = { 10, 11, 18, 19, 26, 27 }

  local function rgba_key(px, u, v)
    local _, _, _, a = px:get(u, v)
    return px:getrgb(u, v) * 256 + a
  end

  M.gate_art = function(art)                                                -- e3ds7
    art = art:copy()
    local W = art.size[1]
    local FOOT = M.GATE_FOOT
    for _, v in ipairs(M.GATE_SLOTS) do
      for u = 25, W - 25 - 1 do art:put(u, v, 0, 0, 0, 0) end
    end
    for _, u0 in ipairs({ 0, W - 16 }) do
      local mid = u0 + 8
      local stone = {}
      for u = u0 + 4, u0 + 11 do
        for v = 48, FOOT - 1 do
          local _, _, _, a = art:get(u, v)
          if a >= 128 then stone[rgba_key(art, u, v)] = true end
        end
      end
      local order = {}
      for u = mid, u0 + 15 do order[#order + 1] = u end
      for u = mid - 1, u0, -1 do order[#order + 1] = u end
      for v = GATE_PILLAR + 12, FOOT - 1 do
        for _, u in ipairs(order) do
          if not stone[rgba_key(art, u, v)] then
            local su = (u >= mid) and (u - 1) or (u + 1)
            art:put(u, v, art:get(su, v))
          end
        end
      end
      for u = u0, u0 + 15 do art:put(u, FOOT, art:get(u, FOOT - 1)) end
    end
    local band = {}
    for u = 24, W - 24 - 1 do
      for v = 36, 45 do band[rgba_key(art, u, v)] = true end
    end
    local half = floor(W / 2)
    local order = {}
    for u = half, W - 1 do order[#order + 1] = u end
    for u = half - 1, 0, -1 do order[#order + 1] = u end
    for v = 36, 45 do
      for _, u in ipairs(order) do
        if not band[rgba_key(art, u, v)] then
          local su = (u >= half) and (u - 1) or (u + 1)
          art:put(u, v, art:get(su, v))
        end
      end
    end
    return art
  end

  M.ever_grande_gate = function(art)                                        -- e3ds7
    local W = art.size[1]
    local back = GATE_TOP
    local lintel = { { 15, back }, { W - 15, back }, { W - 8, back + 7 }, { W, back + 8 }, { W, GATE_FRONT },
      { 0, GATE_FRONT }, { 0, back + 8 }, { 8, back + 7 } }
    local parts = { M.PlanPrism("lintel", lintel, GATE_PILLAR, GATE_TOP, { 40, 48, GATE_FRONT - 1 }) }
    local z0 = M.GATE_FOOT - GATE_DEPTH
    for _, u0 in ipairs({ 0, W - 16 }) do
      parts[#parts + 1] = M.PlanPrism("pillar",
        { { u0, z0 }, { u0 + 16, z0 }, { u0 + 16, M.GATE_FOOT }, { u0, M.GATE_FOOT } },
        0, GATE_PILLAR, { u0 + 4, u0 + 12, M.GATE_FOOT })
    end
    return parts
  end

  M.gate_exact = function(W)                                                -- e3ds7
    local out = { { 0, 0, W, 43 }, { 2, 43, W - 2, 46 } }
    for _, u0 in ipairs({ 0, W - 16 }) do out[#out + 1] = { u0 + 2, 46, u0 + 14, M.GATE_FOOT } end
    return out
  end

  -- under / pillars: Python dicts (cell -> metatile); owned their key set
  M.ever_grande_gate_spec = function(name, x, y, w, path)                   -- e3ds7
    local cg, owned = {}, {}
    local function set(i, j, mt)
      local k = py.key(i, j)
      cg[k] = { i, j, mt }
      owned[k] = { i, j }
    end
    for j = 0, 2 do for i = 0, w - 1 do set(i, j, M.GRASS) end end
    local mts = { 0x23C, 0x23D, 0x23E }
    for j = 0, 2 do
      for n = 1, math.min(#path, #mts) do set(path[n], j, mts[n]) end
    end
    for _, j in ipairs({ 3, 4 }) do
      for _, i in ipairs({ 0, w - 1 }) do set(i, j, M.GRASS) end
    end
    return {
      name = name,
      layout = "LAYOUT_EVER_GRANDE_CITY",
      rect = { x, y, w, 5 },
      ground = { M.GRASS, 0x23C, 0x23D, 0x23E },
      ground_px = true,
      owned = owned,
      cell_ground = cg,
      parts_art = function(art) return M.flat(function() return M.ever_grande_gate(art) end)(M.gate_art(art)) end,
      exact = M.gate_exact(16 * w),
    }
  end

  M.MUSEUM_PILLARS = { { 56, 62 }, { 98, 104 } }                            -- e3ds7

  M.lilycove_museum = function(art)                                         -- e3ds7
    local Tile, Proj, Band, Prism, PlanPrism = M.Tile, M.Proj, M.Band, M.Prism, M.PlanPrism
    local r = M.flat(function() return {
      PlanPrism("museum", { { 0, 52 }, { 160, 52 }, { 160, 96 }, { 0, 96 } }, 0, 44, { 2, 10, 96 }),
      PlanPrism("museum_hall", { { 40, 60 }, { 120, 60 }, { 120, 94 }, { 40, 94 } }, 0, 68, { 42, 50, 94 }) } end)(art)
    local parts, tex = r[1], r[2]
    local band = Tile(70, 66, 78, 72, nil, 44)
    local top = Proj(52, 66)
    local front = Proj(66, 72)
    for i0, xx in ipairs(M.MUSEUM_PILLARS) do
      local i, x0, x1 = i0 - 1, xx[1], xx[2]
      parts[#parts + 1] = Prism(string.format("museum_beam_%d", i), x0, x1,
        { { 110, 38 }, { 110, 44 }, { 96, 44 }, { 96, 38 } },
        { [0] = front, [1] = top }, { Band(38, 45, band, 110) }, nil, nil, { 2, 3 })
      for k0, row in ipairs({ { 23, 38, { 72, 87 } }, { -3, 23, { 88, 90 } } }) do
        local k, y0, y1, rows = k0 - 1, row[1], row[2], row[3]
        local uu = ({ { 57, 62 }, { 97, 102 } })[i + 1]
        local u0, u1 = uu[1], uu[2]
        local face
        if k == 0 then face = Tile(u0, rows[1], u1, rows[2], nil, y1)
        else face = Tile(64, 87, 72, 95, nil, y1) end
        parts[#parts + 1] = Prism(string.format("museum_pillar_%d_%d", i, k), x0, x1,
          { { 110, y0 }, { 110, y1 }, { 105, y1 }, { 105, y0 } },
          { [0] = face, [2] = face }, { Band(y0, y1, face, 110) }, nil, nil, { 1, 3 })
      end
    end
    local white = Tile(64, 87, 72, 95)
    local rail = { { 124, -16.5 }, { 124, -16.25 }, { 121.5, -10.25 }, { 111, -4.25 }, { 97, 3.75 }, { 90, 7.75 },
      { 90, -16.5 } }
    local all = {}
    for n = 0, #rail - 1 do all[#all + 1] = n end
    for i0, e in ipairs({ { 64, 64.25, false }, { 95.75, 96, true } }) do
      local a, b, west = e[1], e[2], e[3]
      parts[#parts + 1] = Prism(string.format("museum_rail_%d", i0 - 1), a, b, rail, nil,
        { Band(-17, 5, white, 124) }, west, not west, all)
    end
    parts[#parts + 1] = Prism("museum_canopy", 62, 98, { { 110, 38 }, { 110, 44 }, { 96, 44 }, { 96, 38 } },
      { [0] = front, [1] = top }, nil, false, false, { 2, 3 })
    parts[#parts + 1] = Prism("museum_doorway", 62, 98, { { 96.5, 24 }, { 96.5, 38 }, { 96, 38 }, { 96, 24 } },
      { [0] = Tile(64, 73, 96, 79, nil, 38) }, nil, false, false, { 1, 2, 3 })
    return { parts, tex, is_tuple = true }
  end
end
