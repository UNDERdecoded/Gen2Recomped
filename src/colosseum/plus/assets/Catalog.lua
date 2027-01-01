-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ ASSET LIBRARY (assets round 1): the PIECE CATALOG (COLOSSEUM_PLUS.md 17).
--
-- One data file per theme in assets/catalog/<theme>.lua (plain Lua data, no code):
--
--   return {
--     kind = "pieces", theme = "phenac", title = "Phenac City",
--     room = "M1_out",                      -- the default source room (a disc room NAME: by reference)
--     list = {
--       { id = "palm_a", title = "Palm (tall)", tags = { "palm", "plant", "tree" },
--         box = { x0, y0, z0, x1, y1, z1 },  -- room units: the islands inside it are the piece
--         pick = "islands" | "tris", mats = { n, ... }?, drop = { box, ... }?, tol = u?,
--         room = "<other room>"?, pivot = "base" | "center" | { x, y, z }, yaw = deg?, scale = s?,
--         coll = "auto" | "none" | { "cyl", r = u } | { "box", w = u, d = u } },
--       -- an ORIGINAL model (Blender .glb, PlusModelImport) in the same library:
--       { id = "reed_a", model = "plus:reed_a", tags = { ... }, coll = ... },
--     },
--   }
--
-- A + room places one as a prop: props = { { id, piece = "<theme>.<id>", x, y, z, f, scale?, coll? } }
-- (PlusField -> Pieces.fieldModel / PlusModelImport.fieldModel). Pieces are found by
-- "<theme>.<id>"; Catalog.search finds them by words in the id, title, tags and theme.

local C = {}
C.DIR = "src/colosseum/plus/assets/catalog/"
-- the themes (file names; also the order of the editor's browser)
C.THEMES = { "phenac", "pyrite", "agate", "relic_forest", "under", "outskirt", "snagem", "mt_battle", "realgam",
  "cipher_lab", "interiors", "signage", "lights", "desert", "original", "picked",
  -- assets round 2: the BUILDING KIT, one theme per town style (assets/BuildKit: original geometry wearing that
  -- town's own atlas sub-textures by reference) + round 2's original models
  "bk_phenac", "bk_pyrite", "bk_agate", "bk_under", "bk_outskirt", "bk_realgam", "bk_snagem", "bk_gateon", "original2" }
C.THEMES[#C.THEMES + 1] = "furnish" -- interiors1: the interior dressing kit (camera-normalised furniture, assets/Furnish.lua)
C.THEMES[#C.THEMES + 1] = "original3" -- road3: the road biomes' / desert's / seabed's original models (tools/colosseum_plus/assets/make_library_models3.py)
C.THEMES[#C.THEMES + 1] = "bk_coast" -- polish2: the coast / island towns' building kit (weathered planks, whitewash, tin roofs)
C.THEMES[#C.THEMES + 1] = "legends" -- legends r4: the freight line's rail pieces (Stand boxcars, the Under's subway train / sleepers)
C.THEMES[#C.THEMES + 1] = "realgam2" -- dischunt1: Realgam's glass tubes / hub / entrance plaza, the tower hall's pedestal / capsule / pillars, the lab pod
C.THEMES[#C.THEMES + 1] = "bk_north" -- polish5: the Northreach outpost's building kit (timber, stone foot, steep tin roofs under snow)
C.THEMES[#C.THEMES + 1] = "mp_town" -- modelsplus3: the WHITE-TOWN kit for Hollowmere (houses, towers, domes, balconies, chimneys, flower boxes; make_library_models_mp3.py)
C.THEMES[#C.THEMES + 1] = "mp_town2" -- modelsplus4: the white-town kit, part 2 (stairs, terrace railing, awning, market stall, planters, wall lamp, twin lamp post; make_library_models_mp4.py)
C.THEMES[#C.THEMES + 1] = "reef1" -- under1: corals, kelp, wrecks, old Orre under water (make_library_models_uw1.py, data/models/library_uw1.lua)
C.THEMES[#C.THEMES + 1] = "roadkit" -- rk1: trees across a way (make_library_models_rk1.py)
C.THEMES[#C.THEMES + 1] = "fossil1" -- fos1: the fossil tower, the laboratory (make_library_models_fos1.py)
C.THEMES[#C.THEMES + 1] = "ocean1" -- ocean1: the open sea (make_library_models_oc1.py)
C.THEMES[#C.THEMES + 1] = "im1" -- im1: insides that match their buildings (make_library_models_im1.py)
C.THEMES[#C.THEMES + 1] = "desert2" -- da1: the deep desert's hidden places (make_library_models_da1.py)
C.THEMES[#C.THEMES + 1] = "radio1" -- rt1: Orre Radio, the desert hauler (make_library_models_rt1.py)
C.THEMES[#C.THEMES + 1] = "road_pola" -- polishA: the road cave mouths (make_library_models_pola.py)
C.THEMES[#C.THEMES + 1] = "legends2" -- legends21: THE BROOD WORKS' originals (incubator racks, cribs, the SHADOW LAMP, shells, valves; make_library_models_l21.py)
C.THEMES[#C.THEMES + 1] = "station_pole" -- polishE: the station / lab / dome gates' steel blast shutter (make_library_models_pole.py)
C.THEMES[#C.THEMES + 1] = "pol_b" -- polishB: the rail handcar (make_library_models_polB.py, data/models/library_polB.lua)
C.THEMES[#C.THEMES + 1] = "ship_k11" -- kyogre11: ship ladders / keel breach / mast foot (make_library_models_k11.py, data/models/library_k11.lua)
C.THEMES[#C.THEMES + 1] = "sea_k16" -- kyogre16: sea stacks / arch / smugglers' shack / cave mouth / reef / tide pool (make_library_models_k16.py, data/models/library_k16.lua)
C.THEMES[#C.THEMES + 1] = "crawler" -- rayquaza6: the SAND-CRAWLER kit (E13; make_library_models_r6.py, data/models/library_r6.lua)
C.THEMES[#C.THEMES + 1] = "glasslab" -- rayquaza7: the GLASS FLATS / GLASS LABYRINTH kit (E14; make_library_models_r7.py, data/models/library_r7.lua)
C.THEMES[#C.THEMES + 1] = "offroad1" -- offroad1: the roads' off-road land (make_library_models_or1.py, data/models/library_or1.lua; road/RoadOffroad1)
C.THEMES[#C.THEMES + 1] = "pg7" -- postgame7: SQ56's SCORCH WASH originals (the retrieval half-track, snare stake, snare net; make_library_models_pg7.py, data/models/library_pg7.lua)
C.THEMES[#C.THEMES + 1] = "pg10" -- postgame10: R13's stargazers' van (make_library_models_pg10.py, data/models/library_pg10.lua)
C.THEMES[#C.THEMES + 1] = "pg13" -- postgame13: R7's freight line (embankment, trestle, tunnel portal, signal box; make_library_models_pg13.py, data/models/library_pg13.lua)
C.THEMES[#C.THEMES + 1] = "road_rh2" -- roadhm2: the per-biome hidden cave mouths (make_library_models_rh2.py, data/models/library_rh2.lua)
C.THEMES[#C.THEMES + 1] = "rb2" -- railbike2: the passenger car's bays, the scenery strips, the train (make_library_models_rb2.py, data/models/library_rb2.lua)
C.THEMES[#C.THEMES + 1] = "rb1" -- railbike1: the rail line's ticket office / timetable / passenger car bays, the bike workshop / jump gap / ramp / trial post (make_library_models_rb1.py, data/models/library_rb1.lua)
C.THEMES[#C.THEMES + 1] = "pg17" -- postgame17: R7's dry gulch (eroded bank, cracked mud, dry channel; make_library_models_pg17.py, data/models/library_pg17.lua)
C.THEMES[#C.THEMES + 1] = "pg16" -- postgame16: R7's tunnel portal as a cliff face (make_library_models_pg16.py, data/models/library_pg16.lua)
C.THEMES[#C.THEMES + 1] = "pg15" -- postgame15: R10's dry well, R11's stranded boat, R12's Ice Vault door (make_library_models_pg15.py, data/models/library_pg15.lua)
C.THEMES[#C.THEMES + 1] = "outbuild1" -- build1: ORRE OUTPOSTS (nodes, buildables, machines, power; make_library_models_ob1.py, data/models/library_ob1.lua; plus/outpost)
C.THEMES[#C.THEMES + 1] = "outbuild2" -- build2: ORRE OUTPOSTS' tools and veins (make_library_models_ob2.py, data/models/library_ob2.lua; plus/outpost)
C.THEMES[#C.THEMES + 1] = "outbuild4" -- build4: ORRE OUTPOSTS' animated door - frame + hinged leaf (make_library_models_ob4.py, data/models/library_ob4.lua; plus/outpost)
C.THEMES[#C.THEMES + 1] = "outbuild3" -- build3: ORRE OUTPOSTS' editor kit (walls, floors, stairs, roofs, details) and the nodes' looks (make_library_models_ob3.py, data/models/library_ob3.lua; plus/outpost)
C.THEMES[#C.THEMES + 1] = "outbuild13" -- build13: ORRE OUTPOSTS' house kits and yard / town pieces (make_library_models_b13.py, data/models/library_b13.lua; plus/outpost)
C.THEMES[#C.THEMES + 1] = "outbuild17" -- build17: ORRE OUTPOSTS' new route resource nodes (make_library_models_b17.py, data/models/library_b17.lua; plus/outpost)
C.THEMES[#C.THEMES + 1] = "outbuild14" -- build14: ORRE OUTPOSTS' warp door frame, rooms behind doors, interior void (make_library_models_b14.py, data/models/library_b14.lua; plus/outpost)
C.THEMES[#C.THEMES + 1] = "summon1" -- summon1: THE SUMMONING SIGNAL (make_library_models_sm1.py, data/models/library_sm1.lua; plus/summon)
C.THEMES[#C.THEMES + 1] = "jump1" -- jump1: WES's JUMP AREAS (running pillars, lookout, abutments, piers, markers; make_library_models_j1.py, data/models/library_j1.lua; plus/jump)
C.THEMES[#C.THEMES + 1] = "glider1" -- glide1: WES's gliders (make_library_models_gl1.py, data/models/library_gl1.lua; plus/glide)
C.THEMES[#C.THEMES + 1] = "egg1" -- eg1: the egg (make_library_models_eg1.py, data/models/library_eg1.lua; plus/egg)
C.THEMES[#C.THEMES + 1] = "camp1" -- camp1: the RUSTFANG RING's enemy camps - tower, palisade, gate, banner, tent, cargo, rack, the four cages (make_library_models_camp1.py, data/models/library_camp1.lua; plus/enemycamp)
C.THEMES[#C.THEMES + 1] = "cpol2" -- cpol2: polish 2 originals (quarry spur / collapse, sunk skiff, reef spine; make_library_models_cpol2.py, data/models/library_cpol2.lua)
C.THEMES[#C.THEMES + 1] = "cpol4" -- cpol4: polish 4 originals (the isles' timber cliff stairs, the net shed; make_library_models_cpol4.py, data/models/library_cpol4.lua)
C.THEMES[#C.THEMES + 1] = "raid31" -- legends31: the research camp's refractor + wall tent, the RAID BEACON (make_library_models_l31.py, data/models/library_l31.lua)
C.THEMES[#C.THEMES + 1] = "ranger2" -- ranger2: the ranger posts' originals (the signal flare case; make_library_models_ranger2.py, data/models/library_ranger2.lua)
C.THEMES[#C.THEMES + 1] = "league3" -- league3: Victory Road's timber shoring (make_library_models_league3.py, data/models/library_league3.lua)
C.THEMES[#C.THEMES + 1] = "league4" -- league4: THE ORRE LEAGUE HALL - body, portal, dome, towers, grand stair, pylons (make_library_models_league4.py, data/models/library_league4.lua)
C.THEMES[#C.THEMES + 1] = "league6" -- league6: THE HALL OF FAME - the mainframe, the healing machine, the data banks (make_library_models_league6.py, data/models/library_league6.lua)
C.THEMES[#C.THEMES + 1] = "aerie" -- cpintro4: THE AERIE'S WRECK - breach (way in), hull section, rotor ring, tube dais, debris, console (make_library_models_cpintro4.py, data/models/library_cpintro4.lua; layout intro/CpiWreckLayout.lua)
C.THEMES[#C.THEMES + 1] = "aerie2" -- cpaerie2: THE AERIE II moored over the Northreach - ship + detail, boarding lift, empty pod cradle, manifest holo table, record terminal (make_library_models_cpaerie2.py, data/models/library_cpaerie2.lua)
C.THEMES[#C.THEMES + 1] = "aerie2b" -- cpaerie2b: RIMEWATCH STATION, the hunters' ice laboratory at the Aerie II's tether - station + detail, containment tank, server cabinets, tracking board (make_library_models_cpaerie2b.py, data/models/library_cpaerie2b.lua)
C.THEMES[#C.THEMES + 1] = "brightvein" -- cpmine3: THE BRIGHTVEIN mine (chapter I9) - ore cart, points lever, shoring set, lantern, gold light crystals, spire, scar, prism mount, sun lens, crystal seal, harvest rig (make_library_models_i9.py, data/models/library_i9.lua)
C.THEMES[#C.THEMES + 1] = "salvage" -- cpsalv2: SKYFALL CAMP - the AERIE rebuild's dry dock (hull + stages), camp kit, the furrow's puzzle pieces (make_library_models_salv.py, data/models/library_salv.lua)
C.THEMES[#C.THEMES + 1] = "statues" -- cpstat1: STATUE PEDESTALS in eleven material families x round / square / tiered / ruin + brazier, light post (make_library_models_cpstat1.py, data/models/library_cpstat1.lua; plus/statue)
C.THEMES[#C.THEMES + 1] = "crowns" -- cpplaces1: THE THREE CROWNS - the montage's own crown set pieces (library_cpworld3/4: perches, spikes, drifts, lightning mast, hunters' camp) as room pieces
C.THEMES[#C.THEMES + 1] = "beastlands" -- cpplaces2: THE ROAMING LANDS - the intro / montage beast lands' trees, standing stones, ruins, boulders (library_cpworld2/3 at room size: data/models/library_cpplaces2.lua)
C.THEMES[#C.THEMES + 1] = "labkit" -- cpmodel2: LAB AND CLINIC - steel lab sign, three lab landmarks, a transit case, a sick bed (data/models/library_cpmodel2.lua)
C.THEMES[#C.THEMES + 1] = "deep1" -- deep1: the deep places under the sea (make_library_models_dp1.py)
C.KIT_PREFIX = "bk_"
-- "picked": pieces made in the editor from the KIT picker's island (PropsBrowser hand-off), exported there
C.ID = "^[%a_][%w_]*$"

C.state = { loaded = false, themes = {}, byRef = {}, list = {}, errors = {}, mtimes = {} }

local function readFile(path)
  local lf = love and love.filesystem
  if lf and lf.read then
    local ok, s = pcall(lf.read, path)
    if ok and type(s) == "string" then return s end
  end
  local f = io.open(path, "rb")
  if not f then return nil end
  local s = f:read("*a")
  f:close()
  return s
end
C.readFile = readFile

local function isNum(v) return type(v) == "number" and v == v and v > -1e6 and v < 1e6 end

-- assets round 4 (DISC FIRST, COLOSSEUM_PLUS.md 17.16): an ORIGINAL entry may name the disc's own equivalent,
--   disc = { ref = "<theme>.<id>", scale = s?, yaw = deg?, coll = ...? }    -- another catalog cut, re-used
--   disc = { room = "<disc room>", box = { ... }, pick?, mats?, drop?, pivot?, yaw?, scale?, coll? }  -- an inline cut
-- The field then cuts the DISC model (by reference, at run time) under the original's id, so every room / road placing
-- it upgrades; the original .glb (`model`) stays as the fallback when the cut cannot be made.
function C.validateDisc(d)
  local errs = {}
  if type(d) == "string" then d = { ref = d } end
  if type(d) ~= "table" then return { "a table { ref = \"theme.id\" } or an inline cut" } end
  if d.ref ~= nil then
    if type(d.ref) ~= "string" or not d.ref:match("^[%a_][%w_]*%.[%a_][%w_]*$") then errs[#errs + 1] = "ref: \"theme.id\"" end
    if d.box ~= nil then errs[#errs + 1] = "a ref OR an inline box, not both" end
  else
    if type(d.room) ~= "string" then errs[#errs + 1] = "room: a disc room name (or a ref)" end
    if type(d.box) ~= "table" or #d.box ~= 6 then errs[#errs + 1] = "box: { x0, y0, z0, x1, y1, z1 }" else
      for k = 1, 6 do if not isNum(d.box[k]) then errs[#errs + 1] = "box: six numbers"; break end end
    end
  end
  if d.scale ~= nil and not (isNum(d.scale) and d.scale > 0.01 and d.scale < 100) then errs[#errs + 1] = "scale: 0.01..100" end
  if d.yaw ~= nil and not isNum(d.yaw) then errs[#errs + 1] = "yaw: degrees" end
  return errs
end

-- the cut definition the field makes for an entry with `disc` -> def (a plain cut def: room, box, ...), theme | nil, why
function C.discDef(def)
  local d = def and def.disc
  if d == nil then return nil, "no disc equivalent" end
  if type(d) == "string" then d = { ref = d } end
  local out = {}
  if d.ref then
    local t, th = C.get(d.ref)
    if not t then return nil, "disc ref " .. tostring(d.ref) .. " is not in the catalog" end
    if t.model or t.kit or t.disc then return nil, "disc ref " .. d.ref .. " is not a disc cut" end
    for k, v in pairs(t) do out[k] = v end
    out.room = t.room or th.room
    out.yaw = (t.yaw or 0) + (d.yaw or 0)
    out.scale = (t.scale or 1) * (d.scale or 1)
  else
    for k, v in pairs(d) do out[k] = v end
  end
  out.id, out.title, out.tags = def.id, def.title, def.tags
  out.coll = d.coll or def.coll
  out.model, out.disc, out.ref = nil, nil, nil
  return out, d
end

-- validate one theme record -> list of error strings
function C.validate(rec, file)
  local errs = {}
  local function err(p, s) errs[#errs + 1] = ("%s: %s: %s"):format(file or "?", p, s) end
  if type(rec) ~= "table" then return { (file or "?") .. ": not a table" } end
  if rec.kind ~= "pieces" then err("kind", "must be \"pieces\"") end
  if type(rec.theme) ~= "string" or not rec.theme:match(C.ID) then err("theme", "a theme name") end
  if rec.room ~= nil and type(rec.room) ~= "string" then err("room", "a disc room name") end
  if type(rec.list) ~= "table" then err("list", "a list of pieces"); return errs end
  if rec.style ~= nil then for _, e in ipairs(require("src.colosseum.plus.assets.BuildKit").validateStyle(rec.style)) do err("style", e) end end
  if rec.disc ~= nil and type(rec.disc) ~= "table" then err("disc", "a list of \"theme.id\" reference pieces") end
  local seen = {}
  for i, p in ipairs(rec.list) do
    local at = ("list[%d]"):format(i)
    if type(p) ~= "table" then err(at, "a table") else
      if type(p.id) ~= "string" or not p.id:match(C.ID) then err(at .. ".id", "an id") elseif seen[p.id] then err(at .. ".id", "duplicate " .. p.id) end
      if type(p.id) == "string" then seen[p.id] = true; at = at .. " " .. p.id end
      if type(p.tags) ~= "table" or #p.tags == 0 then err(at .. ".tags", "at least one tag") end
      if p.kit ~= nil then -- assets round 2: a BUILDING KIT piece (assets/BuildKit), the theme's style dresses it
        for _, e in ipairs(require("src.colosseum.plus.assets.BuildKit").validate(p.kit)) do err(at, e) end
        if p.box ~= nil or p.model ~= nil then err(at, "a kit piece has no box / model") end
        if type(rec.style) ~= "table" then err(at, "a kit piece needs its theme's style") end
      elseif p.model ~= nil then
        if type(p.model) ~= "string" or not p.model:match("^plus:[%a_][%w_]*$") then err(at .. ".model", "\"plus:<id>\" (an original model)") end
        if p.box ~= nil then err(at, "a piece is a cut (box) OR an original model, not both") end
        if p.disc ~= nil then for _, e in ipairs(C.validateDisc(p.disc)) do err(at .. ".disc", e) end end -- assets4: DISC FIRST
      else
        if type(p.box) ~= "table" or #p.box ~= 6 then err(at .. ".box", "{ x0, y0, z0, x1, y1, z1 }") else
          for k = 1, 6 do if not isNum(p.box[k]) then err(at .. ".box", "six numbers") break end end
          if isNum(p.box[1]) and isNum(p.box[4]) and (p.box[1] > p.box[4] or p.box[2] > p.box[5] or p.box[3] > p.box[6]) then err(at .. ".box", "min before max") end
        end
        if not (p.room or rec.room) then err(at .. ".room", "a source room (or the theme's room)") end
        if p.room ~= nil and type(p.room) ~= "string" then err(at .. ".room", "a disc room name") end
        if p.pick ~= nil and p.pick ~= "islands" and p.pick ~= "tris" then err(at .. ".pick", "islands or tris") end
        for _, k in ipairs({ "mats", "dropMats" }) do
          if p[k] ~= nil then
            if type(p[k]) ~= "table" then err(at .. "." .. k, "a list of material numbers") else
              for _, v in ipairs(p[k]) do if type(v) ~= "number" or v < 1 or v % 1 ~= 0 then err(at .. "." .. k, "material numbers (1-based)") break end end
            end
          end
        end
        if p.drop ~= nil then
          if type(p.drop) ~= "table" then err(at .. ".drop", "a list of boxes") else
            for _, d in ipairs(p.drop) do if type(d) ~= "table" or #d ~= 6 then err(at .. ".drop", "boxes of six numbers") break end end
          end
        end
        local pv = p.pivot
        if pv ~= nil and pv ~= "base" and pv ~= "center" and not (type(pv) == "table" and #pv == 3) then err(at .. ".pivot", "base, center or { x, y, z }") end
      end
      if p.scale ~= nil and not (isNum(p.scale) and p.scale > 0.01 and p.scale < 100) then err(at .. ".scale", "0.01..100") end
      if p.yaw ~= nil and not isNum(p.yaw) then err(at .. ".yaw", "degrees") end
      local c = p.coll
      if c ~= nil and c ~= "auto" and c ~= "none" and not (type(c) == "table" and (c[1] == "cyl" or c[1] == "box" or c[1] == "boxes")) then -- polish3: "boxes" (a bridge's rails)
        err(at .. ".coll", "auto, none, { \"cyl\", r }, { \"box\", w, d } or { \"boxes\", { x0, z0, x1, z1 }, ... }")
      end
      if p.title ~= nil and type(p.title) ~= "string" then err(at .. ".title", "text") end
    end
  end
  return errs
end

-- (re)load every theme file. read(path) -> source (default: love.filesystem, else io)
function C.load(read, dir)
  read = read or readFile
  dir = dir or C.DIR
  local st = { loaded = true, themes = {}, byRef = {}, list = {}, errors = {}, mtimes = {} }
  for _, th in ipairs(C.THEMES) do
    local path = dir .. th .. ".lua"
    local src = read(path)
    if src then
      local fn, lerr = load(src, "=" .. path, "t", {})
      local ok, rec = false, lerr
      if fn then ok, rec = pcall(fn) end
      if not ok then st.errors[#st.errors + 1] = path .. ": " .. tostring(rec) else
        local errs = C.validate(rec, path)
        for _, e in ipairs(errs) do st.errors[#st.errors + 1] = e end
        if type(rec) == "table" and type(rec.list) == "table" then
          if rec.theme ~= th then st.errors[#st.errors + 1] = path .. ": theme must be \"" .. th .. "\"" end
          st.themes[#st.themes + 1] = rec
          for _, p in ipairs(rec.list) do
            if type(p) == "table" and type(p.id) == "string" then
              local ref = th .. "." .. p.id
              if not st.byRef[ref] then
                st.byRef[ref] = { def = p, theme = rec, ref = ref }
                st.list[#st.list + 1] = st.byRef[ref]
              end
            end
          end
        end
      end
      if love and love.filesystem and love.filesystem.getInfo then
        local okI, fi = pcall(love.filesystem.getInfo, path)
        st.mtimes[path] = okI and fi and fi.modtime or nil
      end
    end
  end
  -- assets4: every DISC FIRST ref names a disc cut of the catalog
  for _, e in ipairs(st.list) do
    local d = e.def.disc
    local ref = type(d) == "string" and d or (type(d) == "table" and d.ref)
    if ref then
      local t = st.byRef[ref]
      if not t then st.errors[#st.errors + 1] = e.ref .. ".disc: no piece " .. tostring(ref)
      elseif t.def.model or t.def.kit or t.def.disc then st.errors[#st.errors + 1] = e.ref .. ".disc: " .. ref .. " is not a disc cut" end
    end
  end
  pcall(function() require("src.colosseum.plus.assets.TrueColl").apply(st.byRef) end) -- cpcoll1: the true solid sizes of our own models (typed boxes were twice the piece)
  C.state = st
  return st
end

local function ensure() if not C.state.loaded then C.load() end return C.state end

-- "theme.id" -> def, theme record
function C.get(ref)
  local e = ensure().byRef[ref]
  if not e then return nil end
  return e.def, e.theme
end

function C.all() return ensure().list end
function C.count() return #ensure().list end

-- per theme: { [theme] = count }
function C.counts()
  local out = {}
  for _, e in ipairs(ensure().list) do out[e.theme.theme] = (out[e.theme.theme] or 0) + 1 end
  return out
end

-- words (space separated, all must match) against "theme id title tags" -> list of entries
function C.search(q, theme)
  local out = {}
  local words = {}
  for w in tostring(q or ""):lower():gmatch("%S+") do words[#words + 1] = w end
  for _, e in ipairs(ensure().list) do
    if not theme or e.theme.theme == theme then
      local hay = e.ref:lower() .. " " .. tostring(e.def.title or ""):lower() .. " " .. table.concat(e.def.tags or {}, " "):lower()
      local ok = true
      for _, w in ipairs(words) do if not hay:find(w, 1, true) then ok = false; break end end
      if ok then out[#out + 1] = e end
    end
  end
  return out
end

-- a piece made live (the editor's KIT hand-off): joins the "picked" theme until the next load
function C.addLive(def, room)
  local st = ensure()
  local th
  for _, t in ipairs(st.themes) do if t.theme == "picked" then th = t end end
  if not th then th = { kind = "pieces", theme = "picked", title = "Picked in the editor", room = room, list = {} }; st.themes[#st.themes + 1] = th end
  def.room = def.room or room
  th.list[#th.list + 1] = def
  local ref = "picked." .. def.id
  st.byRef[ref] = { def = def, theme = th, ref = ref }
  st.list[#st.list + 1] = st.byRef[ref]
  return ref
end

-- hot reload: did a theme file change on disk (love.filesystem modtime)?
function C.changed()
  if not (love and love.filesystem and love.filesystem.getInfo) then return false end
  for path, mt in pairs(C.state.mtimes or {}) do
    local okI, fi = pcall(love.filesystem.getInfo, path)
    if okI and fi and fi.modtime ~= mt then return true end
  end
  return false
end

return C
