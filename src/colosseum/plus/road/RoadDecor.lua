-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ OPEN ROAD, ROAD round 1: the ORRE LOOK of a road segment from the ASSET LIBRARY
-- (COLOSSEUM_PLUS.md 15.13 follow-ups 3, 4 and 6; section 17): disc pieces (cut at run time from the
-- player's own rooms, by reference) and the library's original models, placed as field actors:
--   * the TOWN IMPOSTORS beyond each end's gate, composed from that town's own pieces (Phenac's wall
--     blocks / houses / mart tower / palms, Pyrite's ore works / water tank / sheds, the Stand's
--     locomotive / fences / drums, Agate's root houses and spire trees, Realgam's columns and domes, the
--     lab's truck and tanks, the hideout's engine block and wreck, the Under's girder tower) - the box
--     impostors of round 6 stay only as the fallback when a piece cannot be cut;
--   * the GATES' flanks: the Stand's broken fence runs either side of the pillars, a signpost;
--   * ROADSIDE rocks (the Snagem desert's hoodoos / boulders / ledges, Mt. Battle's bushes on green
--     segments) scattered from the segment's seed off the road, out of rivers and pools, with colliders;
--   * a STOP's own `decor` (road units around the stop: tents, crates, palms, reeds ...).
-- Pieces are lit by the road's clock light set (as in assembled rooms, assets/PiecesField.light) and
-- hidden beyond the draw distance (DRAW_FAR; LOW / phones DRAW_FAR_LOW) so far props cost no draw calls.

local M = {}
M.DRAW_FAR = 5200
M.DRAW_FAR_LOW = 3200
M.stats = { placed = 0, failed = 0, impostors = 0, scatter = 0, hidden = 0 }

-- town compositions: { piece, x (across, + = left riding toward the town), d (beyond the gate), f (deg), scale }
M.TOWNS = {
  stand = { -- rpol1 (ROAD-POLISH r1): the Outskirt crates / locomotive cars / generator slab drew as pale flat lilac boxes once merged
    -- into the road's static dressing (road/RoadMerge; kit rpol1 out/app_pieces_b.log, shots rpbpcs_*): fitting library pieces instead
    { "rb2.loco", -220, 320, 90, 1.9 }, { "pyrite.water_tank", 230, 560, 0, 1.6 },
    { "cipher_lab.generator", 240, 300, 20, 1.2 }, { "outskirt.drums_green_trio", 140, 200, 0, 1.2 },
    { "pyrite.crate_stack_a", -140, 220, 15, 1.2 }, { "pyrite.crates_red_teal", 300, 420, -30, 1.2 },
    { "outskirt.wagon_wheel", -110, 180, 0, 1.2 }, { "pyrite.barrel_sheet", -330, 600, 10, 1.3 },
  },
  city = {
    { "phenac.wall_block", -260, 380, 0, 6 }, { "phenac.wall_block", 260, 380, 0, 6 }, { "phenac.wall_block", -520, 380, 0, 6 },
    { "phenac.wall_block", 520, 380, 0, 6 }, { "phenac.house_a", -420, 640, 0, 1.6 }, { "phenac.round_house", 330, 660, 0, 1.6 },
    { "phenac.mart_tower", 60, 900, 0, 2.2 }, { "phenac.house_b", -120, 780, 30, 1.6 }, { "phenac.palm", -150, 300, 0, 1.4 },
    { "phenac.palm", 150, 300, 0, 1.4 }, { "phenac.palm_planter", -300, 520, 0, 1.3 }, { "phenac.palm_planter", 300, 520, 0, 1.3 },
  },
  mine = {
    { "pyrite.ore_works", -300, 560, 0, 1.3 }, { "pyrite.furnace_shed", 280, 460, 0, 1.5 }, { "pyrite.water_tank", 460, 760, 0, 1.8 },
    { "pyrite.crate_stack_a", -140, 240, 20, 1.2 }, { "pyrite.barrel_group", 150, 220, 0, 1.2 }, { "pyrite.crates_red_teal", 210, 330, -15, 1.2 },
    { "pyrite.pipe_u", -90, 330, 90, 1.4 },
  },
  village = {
    { "agate.root_house", -330, 520, 0, 1.6 }, { "agate.moss_house", 300, 600, 0, 1.6 }, { "agate.spire_tree_a", -180, 300, 0, 2.2 },
    { "agate.spire_tree_b", 200, 340, 0, 2.2 }, { "agate.spire_tree_c", -480, 760, 0, 2.6 }, { "agate.spire_tree_d", 480, 800, 0, 2.6 },
    { "agate.root_arch", 0, 700, 0, 1.8 }, { "agate.stump", 120, 220, 0, 1.3 }, { "mt_battle.bush_a", -100, 200, 0, 1.5 },
    { "mt_battle.bush_b", 90, 260, 0, 1.5 },
  },
  mountain = {
    { "desert.stone_peak_a", -420, 900, 0, 30 }, { "desert.stone_peak_b", 380, 1000, 0, 34 }, { "desert.stone_peak_c", 0, 1200, 0, 40 },
    { "mt_battle.hedge_row_a", -130, 220, 0, 1.4 }, { "mt_battle.hedge_row_b", 130, 220, 0, 1.4 }, { "mt_battle.bush_c", -220, 360, 0, 1.6 },
    { "mt_battle.bush_d", 230, 380, 0, 1.6 }, { "mt_battle.flower_orange", -90, 160, 0, 1.2 }, { "mt_battle.flower_pink", 90, 160, 0, 1.2 },
  },
  tower = {
    { "realgam.tower_column", 0, 1000, 0, 1.6 }, { "realgam.glass_column", -320, 640, 0, 1.6 }, { "realgam.glass_column", 320, 640, 0, 1.6 },
    { "realgam.sphere_tank", -460, 820, 0, 1.5 }, { "realgam.dome_pod", 420, 840, 0, 1.6 }, { "realgam.capsule_column", -160, 420, 0, 1.4 },
    { "realgam.capsule_column", 160, 420, 0, 1.4 }, { "realgam.planter_wall", -140, 260, 0, 1.2 }, { "realgam.planter_wall", 140, 260, 0, 1.2 },
  },
  lab = {
    { "cipher_lab.cipher_truck", -200, 300, 70, 1.6 }, { "cipher_lab.generator", 220, 380, 0, 1.5 }, { "cipher_lab.steel_cylinders", 300, 560, 0, 1.6 },
    { "cipher_lab.metal_crates", -260, 520, 15, 1.5 }, { "cipher_lab.duct_block", 0, 760, 0, 2.4 }, { "cipher_lab.pipe_post_a", -120, 200, 0, 1.4 },
    { "cipher_lab.pipe_post_b", 120, 200, 0, 1.4 },
  },
  hideout = {
    { "snagem.hideout_engine", 0, 700, 0, 1.6 }, { "snagem.wreck_hull", -300, 480, 30, 1.4 }, { "snagem.scrap_plate", 220, 300, -20, 1.5 },
    { "snagem.scrap_bars", -160, 260, 10, 1.5 }, { "snagem.scrap_block", 300, 520, 0, 1.5 }, { "desert.hoodoo_pair", -520, 820, 0, 2.2 },
    { "desert.hoodoo_a", 540, 860, 0, 2.4 },
  },
  under = {
    { "under.girder_tower", 0, 700, 0, 1.4 }, { "under.lamp_platform", -260, 420, 0, 1.4 }, { "under.duct_corrugated", 260, 460, 90, 1.4 },
    { "under.crates_barrels", -150, 240, 0, 1.3 }, { "under.vent_pipe", 160, 260, 0, 1.4 }, { "under.awning", 320, 620, 0, 1.4 },
  },
}

-- roadside scatter by terrain style (the segment's `decor.scatter` list overrides)
M.SCATTER = {
  desert = { "desert.hoodoo_a", "desert.hoodoo_b", "desert.boulder_a", "desert.boulder_b", "desert.rock_trio", "desert.rock_ledge",
    "desert.rock_pair_tall", "desert.rock_stack", "desert.mushroom_rock", "original.desert_shrub", "original.desert_shrub", "desert.rock_cluster" },
  canyon = { "desert.rock_ledge", "desert.rock_blocks", "desert.rock_split", "desert.boulder_c", "desert.boulder_d", "desert.hoodoo_pair", "desert.rock_shards" },
  green = { "mt_battle.bush_a", "mt_battle.bush_b", "mt_battle.bush_c", "mt_battle.fern_cluster_a", "original.desert_shrub", "desert.boulder_e",
    "mt_battle.bush_e", "desert.stone_a" },
  salt = { "desert.stone_a", "desert.stone_b", "desert.rock_flat_a", "desert.rock_flat_b", "original.desert_shrub", "desert.boulder_f" },
}

local function hash(i, seed)
  local h = (i * 73856093 + seed * 19349663) % 2147483647
  h = (h * 48271 + 11) % 2147483647
  h = (h * 48271) % 2147483647
  return h / 2147483647
end
M.hash = hash

-- the roadside scatter spots of a segment (pure: tests): { { piece, x, z, f, scale } } in road units
function M.scatterSpots(seg, def)
  local d = def.decor or {}
  local list = d.scatter or M.SCATTER[d.style or "desert"] or M.SCATTER.desert
  local every = d.every or 520
  local out = {}
  local seed = (tonumber(def.seed) or 11) + 101
  local n = 0
  local RR = require("src.colosseum.plus.road.RoadRiver")
  for z = 1700, seg.length - 1700, every do
    n = n + 1
    for side = -1, 1, 2 do
      local h = hash(n * 2 + (side + 1) / 2, seed)
      if h > 0.25 then
        local off = 150 + hash(n * 7 + side, seed + 3) * 520
        local zz = z + (hash(n * 5 + side, seed + 5) - 0.5) * every * 0.8
        local x = seg.roadX(zz) + side * off
        local ok = true
        if seg.water then
          local cls, _, rv, dd = RR.waterAt(seg.water, x, zz)
          if cls or (rv and rv.pts and dd and dd < rv.hw + rv.bank + 40) then ok = false end
          for _, pl in ipairs(seg.water.pools) do if (x - pl.x) ^ 2 + (zz - pl.z) ^ 2 < (pl.r + pl.flat) ^ 2 then ok = false end end
        end
        for _, st in ipairs(def.stops or {}) do if (x - st.x) ^ 2 + (zz - st.z) ^ 2 < ((st.r or 200) + 80) ^ 2 then ok = false end end
        for _, b in ipairs(def.buildable or {}) do if (x - b.x) ^ 2 + (zz - b.z) ^ 2 < ((b.r or 150) + 60) ^ 2 then ok = false end end -- postgame15: the BUILD agent's open lots stay clear
        if ok and seg.bores11 then local B11 = package.loaded["src.colosseum.plus.road.RoadBore11"]; if B11 and B11.blocks and B11.blocks(seg, x, zz, 60) then ok = false end end -- build11: no roadside piece in a tunnel / cave (road/RoadBore11)
        if ok then
          local piece = list[1 + math.floor(hash(n * 11 + side, seed + 7) * #list) % #list]
          out[#out + 1] = { piece, x, zz, math.floor(hash(n * 13 + side, seed + 9) * 360), 1 + hash(n * 17 + side, seed + 11) * 0.9 }
        end
      end
    end
  end
  return out
end

-- place one piece (road units) -> actor | nil, why
local function place(st, f, content, ref, x, z, fdeg, scale, collide)
  do local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; if RP and RP._entering then RP.yieldPoint() end end -- road9: a staged enter gives the frame back here
  local Pieces = require("src.colosseum.plus.assets.Pieces")
  local Actor = require("src.colosseum.field.FieldActor")
  local ok, m, why = pcall(Pieces.fieldModel, f, ref, scale or 1, content)
  if not ok then why = m; m = nil end
  if not (m and m.mesh) then M.stats.failed = M.stats.failed + 1; return nil, why or (m and m.err) or "no mesh" end
  local wx, wz = st.frame:toWorld(x, z)
  local y = st.decorHeight and st.decorHeight(wx, wz) or st.coll:sample(wx, wz) -- road3: biome decor reads the height function (no chunk grid built on the main thread)
  local a = Actor.new(m, nil, wx, y - 0.5, wz, st.frame:facingToWorld(fdeg or 0))
  a.radius = 0
  a.roadDecor = true
  a.pieceRef = ref -- road6: which library piece (tests / the forest trees' proof)
  a.lodKeep = true
  pcall(require("src.colosseum.plus.foliage.FieldFoliage").attach, f, a, ref, ("%.0f_%.0f"):format(wx, wz)) -- cptrees1: a C+ library tree draws as a leaf-card tree (plus/foliage/FieldFoliage; noMerge)
  local fit1 = require("src.colosseum.plus.assets.CollFit").road(st, a, m.piece, collide) -- collfit1: the model's own outline
  if not fit1 and collide ~= false and m.piece and m.piece.coll and m.piece.coll.kind ~= "none" then
    local r = m.piece.coll.r or math.min(m.piece.coll.w or 6, m.piece.coll.d or 6)
    r = math.max(2, math.min(60, r))
    st.coll:addCircle(wx, wz, r)
    a.collCircle = st.coll.circles and st.coll.circles[#st.coll.circles] -- cpres1: the piece's own collider (scaled with it; parked while a harvested node regrows)
  end
  do local okS, RS = pcall(require, "src.colosseum.plus.road.RoadSolid1"); if okS and RS.ON then pcall(RS.after, st, a, m, ref, wx, wz, collide) end end -- cpres1: big rocks / trunks with no catalog collider get one (road/RoadSolid1)
  st.decor[#st.decor + 1] = a
  -- road3: decor is NOT a field person any more (f.npcs): the field's walk step tested Wes against every one of the
  -- ~300-600 pieces per sub-step (Move33.tryMove) and animated each - 20+ ms a frame walking on the seabed. The road draws
  -- st.decor itself (RoadPatch.draw3d); the pieces' colliders are the terrain collision's circles, as before.
  M.stats.placed = M.stats.placed + 1
  return a
end
M.place = place
-- roadsolid2: a hand-placed building is solid as its catalog says, not one circle of 60 u (assets/CollFit.cover)
function M.cover2(st, a)
  if not a or type(a.pieceRef) ~= "string" or a.pieceRef:find("^ocean1%.") then return end -- (the sea's reefs and bars keep theirs: boats and surfers pass close by)
  pcall(require("src.colosseum.plus.assets.CollFit").cover, st, a, a.decScale or 1)
end

-- build everything for a road visit; returns { a = true / b = true } for the ends that got piece impostors
function M.build(st, f, session)
  st.decor = st.decor or {}
  local def = st.segDef
  local seg = st.seg
  local content = session and session.watcher and session.watcher.content
  local got = {}
  local Gate = require("src.colosseum.plus.road.RoadGate")
  for _, which in ipairs({ "a", "b" }) do
    local e = def[which] or {}
    local imp = e.impostor or {}
    local style = imp.style or (which == "a" and "stand" or "city")
    local list = imp.pieces or M.TOWNS[style]
    if (st.vista and st.vista[which]) or def.sea or def.seabed then list = nil end -- ROAD round 2: the real place stands there (road/RoadVista)
    if list and imp.pieces ~= false then
      local zg = which == "a" and st.gateZ or (seg.length - st.gateZ)
      local sgn = which == "a" and -1 or 1
      local n, fails = 0, 0
      for _, p in ipairs(list) do
        local z = zg + sgn * p[3]
        if z > 0 and z < seg.length then
          -- across in the road's own sense (riding toward this end): +x = left riding a -> b
          local x = seg.roadX(z) + (which == "a" and -p[2] or p[2])
          local a = place(st, f, content, p[1], x, z, (p[4] or 0) + (which == "a" and 180 or 0), p[5], true)
          if a then n = n + 1 else fails = fails + 1 end
        end
      end
      -- the gate's flanks: broken fence runs either side of the pillars + a signpost
      local yaw = 0
      for _, s in ipairs({ -1, 1 }) do
        if place(st, f, content, "outskirt.fence_run_a", seg.roadX(zg) + s * 190, zg + sgn * 10, 90 + yaw, 1.2, false) then n = n + 1 end
      end
      place(st, f, content, "signage.signpost", seg.roadX(zg - sgn * 120) + 120, zg - sgn * 120, which == "a" and 180 or 0, 1.4, true)
      if n >= math.max(3, #list * 0.5) then got[which] = true; M.stats.impostors = M.stats.impostors + 1 end
      st.impostorFails = (st.impostorFails or 0) + fails
    end
  end
  do local G = require("src.colosseum.plus.road.RoadGate"); if G.MODEL and st.gateZ and not (def.sea or def.seabed) then for _, w in ipairs({ "a", "b" }) do local zg = w == "a" and st.gateZ or (seg.length - st.gateZ); local yaw = math.deg(math.atan2(seg.roadX(zg + 20) - seg.roadX(zg - 20), 40)); place(st, f, content, G.MODEL, seg.roadX(zg), zg, yaw, 1, false) end end end -- polishA round 2: the town gates (library model; RoadGate's pillars keep their colliders)
  -- roadside scatter
  for _, sp in ipairs(M.scatterSpots(seg, def)) do
    local free = true -- fos1: a flat with `clear` keeps the loose rocks off its building
    for _, fl in ipairs(def.flats or {}) do if fl.clear and (sp[2] - fl.x) ^ 2 + (sp[3] - fl.z) ^ 2 < (fl.r + fl.clear) ^ 2 then free = false end end
    if free and place(st, f, content, sp[1], sp[2], sp[3], sp[4], sp[5], true) then M.stats.scatter = M.stats.scatter + 1 end
  end
  pcall(require("src.colosseum.plus.road.RoadBiomeDecor").place, st, f, content, place) -- road3: biome / desert / seabed decor (road/RoadBiomeDecor)
  -- stops' own decor (relative to the stop's centre, road units)
  for _, stop in ipairs(def.stops or {}) do
    for _, p in ipairs(stop.decor or {}) do local a = place(st, f, content, p[1], stop.x + (p[2] or 0), stop.z + (p[3] or 0), p[4], p[5], p.solid ~= false); M.cover2(st, a) end
  end
  -- extra placements (road units)
  for _, p in ipairs((def.decor or {}).place or {}) do local a = place(st, f, content, p[1], p[2], p[3], p[4], p[5], p.solid ~= false); if a then a.rk1 = p.rk end --[[ roadspeed1: which place it belongs to (RoadMerge) ]] if a and p.rk then require("src.colosseum.plus.road.RoadMore1").sized(st, a, p[5] or 1); require("src.colosseum.plus.road.RoadMore1").reach(a) end --[[ roaddress1: a library original was drawn at its own size whatever the data said ]] M.cover2(st, a) if a and p.y then a.y = p.y end --[[ ocean1: `y` = the piece at a set height: what floats or stands in the sea sat on its bed, 60 u down ]] if p.when or p.far then require("src.colosseum.plus.polish.TowerFall1").register(st, a, p) end end -- fos1: + when / far
  pcall(require("src.colosseum.plus.road.RoadFinds").place, st, f, content) -- ROAD round 2: the visible item boxes
  return got
end

M.LAZY605 = true -- droid605 (M.update, M.light: the same answers for less work; false = every piece every frame)
-- droid605: the road is left: PiecesField.light puts the models' own "unlit" back if a room uses them again
function M.leave605(st)
  for _, m in ipairs(st and st.lm605 or {}) do m.litMode = true end
  if st then st.lm605 = nil end
end
-- per frame: light set + draw distance
function M.update(st, f)
  local list = st.decor
  if not list or #list == 0 then return end
  local GS = package.loaded["src.colosseum.GfxSettings"]
  local low = false
  pcall(function() local e = GS and GS.eff and GS.eff(); low = e and (e.preset == "low" or (tonumber(e.drawDistance) or 1) <= 0.6) or false end)
  st.lowDecor = low
  local far = low and M.DRAW_FAR_LOW or M.DRAW_FAR
  local c = f.camTarget or { st.x, 0, st.z }
  local far2 = far * far
  local hidden = 0
  if M.LAZY605 then -- droid605: the same answers, asked only of the pieces near their limit: a block of 32 is looked at again once the camera
    -- has gone as far as its nearest piece stands from its limit (+ one block a frame in turn: a piece hidden or moved by others)
    local B = st.hide605
    if not B or B.list ~= list or B.n ~= #list or B.low ~= low then B = { list = list, n = #list, low = low, go = 0, turn = 0, next = {}, hid = {} }; st.hide605 = B end
    if B.x then B.go = B.go + math.sqrt((c[1] - B.x) ^ 2 + (c[3] - B.z) ^ 2) end
    B.x, B.z = c[1], c[3]
    local nb = math.ceil(B.n / 32)
    B.turn = B.turn % nb + 1
    for b = 1, nb do
      if b == B.turn or not B.next[b] or B.go >= B.next[b] then
        local near, h = math.huge, 0
        for i = b * 32 - 31, math.min(B.n, b * 32) do
          local a = list[i]
          local lim = a.drawFar and (low and a.drawFar * 0.6 or a.drawFar) or far
          local d = math.sqrt((a.x - c[1]) ^ 2 + (a.z - c[3]) ^ 2)
          a.hidden = a.gone or d > lim -- fos1: + gone (polish/TowerFall1)
          if a.hidden then h = h + 1 end
          local s = math.abs(d - lim); if s < near then near = s end
        end
        B.next[b], B.hid[b] = B.go + near * 0.999 - 0.05, h
      end
      hidden = hidden + B.hid[b]
    end
    M.stats.hidden = hidden
    return
  end
  for _, a in ipairs(list) do
    local d2 = (a.x - c[1]) ^ 2 + (a.z - c[3]) ^ 2
    local hide = a.gone or d2 > (a.drawFar and (low and a.drawFar * 0.6 or a.drawFar) ^ 2 or far2) -- road3: small biome decor has a shorter reach
    a.hidden = hide
    if hide then hidden = hidden + 1 end
  end
  M.stats.hidden = hidden
end

-- just before the road's draw (RoadPatch.draw3d, after assets/PiecesField's per-frame light pass, which
-- knows only assembled rooms): every road piece lit by the clock's light set
function M.light(st)
  local lights = st and st.light and st.light.lights
  if not (lights and st.decor) then return end
  local PF = require("src.colosseum.plus.assets.PiecesField")
  local seen = {}
  if M.LAZY605 then -- droid605: the list of different models is kept (looked up again every 30 frames and when the pieces change);
    -- litMode stays "unlit" for PiecesField.light, which otherwise walked every part of every model each frame to undo this
    local K = st.lm605
    if not K or K.list ~= st.decor or K.n ~= #st.decor or K.left <= 0 then
      local old = K
      K = { list = st.decor, n = #st.decor, left = 30 }; st.lm605 = K
      for _, a in ipairs(st.decor) do
        local m = a.m
        if m and not seen[m] and m.piece and m.mesh and m.mesh.parts then
          seen[m] = true; K[#K + 1] = m
          for _, p in ipairs(m.mesh.parts) do p.diffuseLit = true end
        end
      end
      for _, m in ipairs(old or {}) do if not seen[m] then m.litMode = true end end
    end
    K.left = K.left - 1
    local up = PF.lifted(lights)
    for i = 1, #K do
      local m = K[i]
      if m.litMode ~= false and m.mesh and m.mesh.parts then for _, p in ipairs(m.mesh.parts) do p.diffuseLit = true end; m.litMode = false end
      m.rec.lights = m.piece.original and up or lights
    end
    return
  end
  for _, a in ipairs(st.decor) do
    local m = a.m
    if m and not seen[m] and m.piece and m.mesh and m.mesh.parts then
      seen[m] = true
      for _, p in ipairs(m.mesh.parts) do p.diffuseLit = true end
      m.litMode = true
      m.rec.lights = m.piece.original and PF.lifted(lights) or lights
    end
  end
end

return M
