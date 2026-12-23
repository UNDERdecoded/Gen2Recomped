-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ POSTGAME round 7: E14's side quests SQ55 GLASS SHARDS + SQ56 HUNTER'S BOUNTY joined at content load (from
-- postgame/CellKit.apply's "-- postgame3" list). The quests' own roomAdds put TEO, IDRIS, the BOUNTY BOARD, the flats'
-- shards and the wash's mouth on the GLASS FLATS (RAYQUAZA's room, not edited); this module only shapes the new room:
--   * plus:sq56_wash THE SCORCH WASH: its organic floor (plus/lava/LavaShape fill = "rock" through polish/PolishShape -
--     the winding wash, the bays, the two tiers and their stairs; COLOSSEUM_PLUS.md 23), once.
-- Pure on the content tables (tests: colosseum_postgame7_test).

local M = {}
M.ROOMS = { "plus:sq56_wash" }
M.stats = { applied = 0, shaped = 0 }

-- postgame8: the wash's wind-built DUNES (desert/SandDrift1 sculpted sand mounds - built at run time from code, solid circles;
-- no shovel: they are scenery, not dig sites). Added here because a sandDrift prop has no `piece` (the room file's check)
M.DUNES = {
}

-- postgame8 (the coordinator's build-right pass on RAYQUAZA's idle GLASS FLATS: audit density walk 0.95 / near 55 / no
-- landmarks - one open glass sheet): the flats SHAPED through legends/LegendShape (polish/PolishShape over the canyon ground,
-- as ds_rift): broad lanes of fused sand between low red-rock outcrops - the track north to the labyrinth's gate, the camp
-- east (and the wash's mouth), the shard field under the storm, the west scar, TEO's bench, the walk along the labyrinth's
-- face. Every door / trigger / entry / person / obstacle keeps its floor (LegendShape.autoKeep); props the rock covers are
-- dropped unless named in keepProps (the face, the gate, the camp).
M.FLATS = "plus:e14_flats"
-- postgame8 b: wind-built DUNES drifted against the flats' outcrops (desert/SandDrift1 mounds, scenery; spots off the track's
-- centre line, clear of every person / door / trigger / solid prop: kit postgame7 lua7/dunecand.lua)
M.FLATS_DUNES = {
  -- (postgame8 d: boulders crowding the track's edges - the zoomed density line)
  { id = "e14_lane1", piece = "desert.boulder_a", x = 15, y = 0, z = -240, f = 0, scale = 0.5 },
  { id = "e14_lane2", piece = "desert.rock_pair_low", x = -40, y = 0, z = -190, f = 61, scale = 0.5 },
  { id = "e14_lane3", piece = "desert.boulder_c", x = 11, y = 0, z = -120, f = 122, scale = 0.5 },
  { id = "e14_lane4", piece = "desert.rock_split", x = -27, y = 0, z = -60, f = 183, scale = 0.5 },
  { id = "e14_lane5", piece = "desert.boulder_g", x = 32, y = 0, z = 40, f = 244, scale = 0.5 },
  { id = "e14_lane6", piece = "desert.boulder_e", x = -24, y = 0, z = 100, f = 305, scale = 0.5 },
  { id = "e14_lane7", piece = "desert.rock_cluster", x = 20, y = 0, z = 130, f = 6, scale = 0.5 },
  { id = "e14_lane8", piece = "desert.boulder_h", x = -25, y = 0, z = 220, f = 67, scale = 0.5 },
  { id = "e14_lane9", piece = "desert.boulder_d", x = 29, y = 0, z = 250, f = 128, scale = 0.5 },
  { id = "e14_lane10", piece = "desert.boulder_f", x = -10, y = 0, z = 290, f = 189, scale = 0.5 },
}
M.FLATS_SHAPE = {
  keepProps = { "^e14_gate_arch", "^e14_spire", "^e14_face", "^e14_tent", "^e14_console", "^e14_crates", "^e14_camp", "^sq5", "^e14_dead" },
  cave = { cell = 12, wallH = 46, seed = 1407, rough = 0.36, jag = { amp = 16, scale = 46 }, lip = { 0.3, 0.6 },
    paths = {
      { pts = { { 0, 460 }, { 20, 320 }, { -10, 180 }, { 10, 20 }, { -20, -160 }, { 0, -300 }, { 0, -400 } }, w = { 70, 64, 62, 70, 62, 70, 110 } },   -- (postgame8 b: narrower lanes for the density line)
      { pts = { { 10, 20 }, { 140, 70 }, { 250, 80 }, { 340, 50 }, { 440, 40 } }, w = { 70, 76, 130, 110, 90 } },   -- the camp and the wash's mouth
      { pts = { { -10, 180 }, { 120, 150 }, { 230, 150 }, { 300, 180 } }, w = { 56, 56, 64, 64 } },               -- DOREN, the camp's crates
      { pts = { { -20, -160 }, { -140, -170 }, { -250, -235 }, { -320, -215 } }, w = { 70, 70, 110, 80 } },       -- the shard field (IVO)
      { pts = { { -10, 180 }, { -100, 190 }, { -175, 195 } }, w = { 56, 60, 72 } },                               -- the west scar
      { pts = { { 20, 320 }, { -60, 330 }, { -120, 320 } }, w = { 80, 84, 80 } },                                 -- TEO's bench
      { pts = { { -380, -365 }, { -150, -360 }, { 0, -365 }, { 150, -360 }, { 380, -365 } }, w = { 70, 80, 90, 80, 70 } },   -- along the labyrinth's face
    },
    chambers = { { 260, 100, 84 }, { -240, -230, 80 }, { -160, 190, 50 }, { 0, -20, 48 }, { 0, 400, 60 }, { 300, 0, 50 } },
    nooks = { { 120, -260, 40 }, { -300, 60, 40 }, { 160, 300, 34 } },
    pillars = { { 90, -60, 16 }, { -90, 80, 14 }, { 70, 250, 12 }, { 60, 130, 14 }, { -60, 250, 12 }, { -80, -60, 14 }, { 80, -220, 14 }, { 40, 390, 10 }, { 46, 250, 22 }, { -44, 110, 20 }, { 44, -80, 20 }, { -46, -240, 20 }, { 36, 30, 16 }, { -40, 320, 14 }, { -30, 180, 12 }, { 30, -160, 14 }, { -36, -320, 12 }, { 160, 60, 14 }, { -150, -200, 14 }, { -66, 252, 22 }, { -100, 272, 16 }, { -62, 140, 16 }, { -76, 386, 18 }, { 62, 362, 16 }, { -120, 230, 14 }, { 90, 200, 14 }, { -62, 40, 18 }, { 74, -4, 16 }, { -44, -44, 14 }, { 62, 112, 14 }, { -50, -110, 14 }, { 50, -30, 12 } },   -- (b: islands in the track: two lanes round each)
  },
}

-- postgame9 (coordinator: "the GLASS FLATS lost their identity"): after the shape, the GLASS comes back as the dominant look -
--   * every glass piece of the room (shards, fulgurites, spires) the new rock buried is moved to the nearest lane edge (a free
--     spot hugging the rock, clear of people / doors / triggers and the track's line);
--   * fresh crystal CLUSTERS (spire / fulgurite / shard heaps, solid but the shards) line the lanes' edges;
--   * fused-glass SHEETS (the room's `glass` surface) and glints on the lanes' floor, a cold glass sheen in the cracks.
-- (The round-8 sand-drift mounds read as smooth blobs: gone; the wash keeps no dunes either.)
M.TRACK = { { 0, 460 }, { 20, 320 }, { -10, 180 }, { 10, 20 }, { -20, -160 }, { 0, -300 }, { 0, -400 } }
local function segd(x, z, a, b)
  local dx, dz = b[1] - a[1], b[2] - a[2]
  local L2 = dx * dx + dz * dz
  local t = L2 > 0 and math.max(0, math.min(1, ((x - a[1]) * dx + (z - a[2]) * dz) / L2)) or 0
  return math.sqrt((x - a[1] - dx * t) ^ 2 + (z - a[2] - dz * t) ^ 2)
end
function M.glassify(fl)
  if not fl or fl._pg9glass then return 0 end
  fl._pg9glass = true
  local g = fl.ground or {}
  local function inWall(x, z, pad)
    pad = pad or 0
    for _, list in ipairs({ g.walls or {}, g.blocks or {} }) do
      for _, w in ipairs(list) do if x >= w[1] - pad and x <= w[3] + pad and z >= w[2] - pad and z <= w[4] + pad then return true end end
    end
    return x < (g.x0 or -440) + 16 or x > (g.x1 or 440) - 16 or z < (g.z0 or -460) + 16 or z > (g.z1 or 460) - 16
  end
  local poi = {}
  for _, l in ipairs({ "npcs", "triggers", "doors", "finds", "obstacles" }) do for _, e in ipairs(fl[l] or {}) do poi[#poi + 1] = { e.x, e.z } end end
  for _, e in ipairs(fl.entries or {}) do poi[#poi + 1] = { e[1], e[3] } end
  local placed = {}
  local function okSpot(x, z, gap)
    if inWall(x, z, 6) then return false end
    if not inWall(x, z, 22) then return false end                    -- hugs the rock (a lane's edge), never mid-lane
    for _, p in ipairs(poi) do if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < 38 ^ 2 then return false end end
    for i = 1, #M.TRACK - 1 do if segd(x, z, M.TRACK[i], M.TRACK[i + 1]) < 30 then return false end end
    for _, q in ipairs(placed) do if (q[1] - x) ^ 2 + (q[2] - z) ^ 2 < (gap or 40) ^ 2 then return false end end
    return true
  end
  local moved, added = 0, 0
  -- 1. buried glass to the nearest lane edge
  for _, pr in ipairs(fl.props or {}) do
    if type(pr.piece) == "string" and pr.piece:find("^glasslab%.") and not tostring(pr.id):find("^e14_face") and not tostring(pr.id):find("^e14_spire")
      and not tostring(pr.id):find("^e14_gate") and not tostring(pr.id):find("^e14_tent") and not tostring(pr.id):find("^e14_console")
      and not tostring(pr.id):find("^e14_crates") and inWall(pr.x, pr.z, 2) then
      local best
      for r = 12, 160, 8 do
        for k = 0, 15 do
          local a = k / 16 * 2 * math.pi
          local x, z = pr.x + math.cos(a) * r, pr.z + math.sin(a) * r
          if okSpot(x, z, 26) then best = { x, z }; break end
        end
        if best then break end
      end
      if best then pr.x, pr.z = math.floor(best[1]), math.floor(best[2]); placed[#placed + 1] = best; moved = moved + 1 end
    end
  end
  -- 2. new crystal clusters along the lanes' edges (seeded: the same every load)
  local kinds = { "glasslab.spire", "glasslab.fulgurite", "glasslab.shards", "glasslab.fulgurite", "glasslab.spire" }
  local seed = 1409
  local function rnd() seed = (seed * 1103515245 + 12345) % 2147483648; return seed / 2147483648 end
  for z = (g.z0 or -460) + 30, (g.z1 or 460) - 30, 22 do
    for x = (g.x0 or -440) + 30, (g.x1 or 440) - 30, 22 do
      local jx, jz = x + (rnd() - 0.5) * 14, z + (rnd() - 0.5) * 14
      if added < (M.GLASS_MAX or 90) and okSpot(jx, jz, 36) then
        local piece = kinds[1 + math.floor(rnd() * #kinds)]
        local sc = piece == "glasslab.spire" and (0.5 + rnd() * 0.35) or (0.8 + rnd() * 0.5)
        added = added + 1
        placed[#placed + 1] = { jx, jz }
        fl.props[#fl.props + 1] = { id = "e14_g9_" .. added, piece = piece, x = math.floor(jx), y = 0, z = math.floor(jz), f = math.floor(rnd() * 360),
          scale = sc, solid = piece ~= "glasslab.shards", _pg9 = true }
      end
    end
  end
  -- 3. fused-glass sheets on the lanes' floor (the room's own `glass` surface) and glints over them
  local pol = g.polish or {}
  g.polish = pol
  pol.patches = pol.patches or {}
  local sheets = { { 10, 250, 46 }, { -6, 120, 40 }, { 4, -60, 44 }, { -10, -230, 40 }, { 130, 70, 40 }, { 220, 140, 36 }, { -120, -170, 44 },
    { -300, -225, 40 }, { -100, 190, 34 }, { -50, 330, 30 }, { 200, -360, 40 }, { -200, -360, 40 }, { 60, -150, 30 }, { -40, 40, 30 } }
  for _, sh in ipairs(sheets) do
    pol.patches[#pol.patches + 1] = { x = sh[1], z = sh[2], r = sh[3], s = "glass", tint = { 206 + (sh[3] % 20), 228, 236 }, _pg9 = true }
  end
  fl.spire = fl.spire or {}
  fl.spire.glass = fl.spire.glass or {}
  local gl = fl.spire.glass
  gl.glints = gl.glints or {}
  for _, sh in ipairs(sheets) do gl.glints[#gl.glints + 1] = { sh[1] - sh[3], sh[2] - sh[3], sh[1] + sh[3], sh[2] + sh[3], n = 10 } end
  fl.look = fl.look or {}
  fl.look.decals = fl.look.decals or {}
  for _, sh in ipairs(sheets) do fl.look.decals[#fl.look.decals + 1] = { sh[1], sh[2], sh[3] * 1.4, sh[3], 0, kind = "cracks", c = { 150, 190, 210 }, a = 0.35 } end
  M.stats.glassMoved, M.stats.glassAdded = moved, added
  return moved + added
end

function M.apply(c)
  local rooms = c and c.rooms
  if type(rooms) ~= "table" then return false, "no rooms" end
  pcall(require, "src.colosseum.plus.umbral.WashBackdrop") -- postgame8: the wash's land past the edges (backdrop kind "mesas")
  for _, id in ipairs(M.ROOMS) do
    local room = rooms[id]
    if room and room.shape and not room._lavaShape then
      local ok = pcall(require("src.colosseum.plus.lava.LavaShape").apply, room)
      if ok then M.stats.shaped = M.stats.shaped + 1 end
    end
  end
  local fl = rooms[M.FLATS]
  if fl and not fl._shape12 then
    local okL, LS = pcall(require, "src.colosseum.plus.legends.LegendShape")
    if okL then LS.ROOMS[M.FLATS] = LS.ROOMS[M.FLATS] or M.FLATS_SHAPE; local okA = pcall(LS.apply, fl); if okA then M.stats.flats = true end end
  end
  if fl and not fl._pg8dunes then
    fl._pg8dunes = true
    fl.props = fl.props or {}
    for _, d in ipairs(M.FLATS_DUNES) do local cp = {}; for k, v in pairs(d) do cp[k] = v end; fl.props[#fl.props + 1] = cp end
  end
  if fl and fl._shape12 then pcall(M.glassify, fl) end
  local w = rooms["plus:sq56_wash"]
  if w and not w._pg8dunes then
    w._pg8dunes = true
    w.props = w.props or {}
    for _, d in ipairs(M.DUNES) do local cp = {}; for k, v in pairs(d) do cp[k] = v end; w.props[#w.props + 1] = cp end
  end
  M.stats.applied = M.stats.applied + 1
  return true
end

return M
