-- COLOSSEUM+ KYOGRE room "plus:hollowmere": HOLLOWMERE, the CRATER CITY (COLOSSEUM_PLUS.md 27.4; user request 2026-12-18 -
-- a city reached by DIVE through an underwater cave, surfacing in a crater's lake; coordinator's decision: an ORIGINAL city -
-- its own name, layout, buildings, people and story in the Colosseum look). An old crater ringed by cliffs out at sea,
-- open only to the sky; its lake is fed by the sea through the MERE TUNNEL below. The MERE WARDENS keep the TIDE SHRINE on
-- the island in the lake: its bell rings with the tide.
--
-- KYOGRE round 2: the USER's layout (2026-12-19, a 2D reference map kept in scratch only - a layout guide, nothing copied;
-- "at the top of the ocean they should see the ring around the town, only accessible via the dive mechanic ... the dark
-- water in the south is where you would come up"). Its COMPOSITION in 3D, our own buildings, names and people:
--   * the CRATER RING all round (plus/ocean/OceanShape + OceanRock: 300 u walls on the north / east / west, LAYERED strata;
--     a low lip of rock on the camera's south side); from the SEA it is the ring HOLLOWMERE_RING on the sea map (road/RoadSea
--     cliff rings: no landing, no way in from the surface);
--   * THE MERE fills the SOUTH half: ONE outline (bays, headlands, an inlet round the island), its DEEP DARK WATER
--     at the far south - the DIVE down to the Mere Tunnel and the place Wes comes up; rocky islets; GRASSY BANKS with trees
--     on the south-west and south-east shores;
--   * THE TIDE SHRINE on an ISLAND in the north of the mere - the landmark - reached by two stone CAUSEWAYS from the WEST
--     and EAST PLAZAS (white stone; the MERE HOUSE and the MERE STORES stand on the east plaza);
--   * the TOWN TERRACED UP THE WALLS: the WEST / EAST TERRACES (24), the NW / NE TERRACES (48), the NORTH TERRACE (30) over
--     the north shore and the ARCHIVE TERRACE (56) at the top; stairways between them all; the wardens' homes sunk into the
--     rock; lamps, flower beds and trees on every level;
--   * FALLS from the walls and the SKY's light through the crater's mouth (plus/ocean/OceanLook).
-- Pieces: the coast building kit, the library's coast / harbour originals, Phenac / Mt. Battle / Relic Forest pieces by
-- reference; the rock and paving are disc atlas rectangles by reference; the falls, lake and shafts are plus/ocean's.
local ROCK = { room = "M2_out", mat = 7, px = { 356, 724, 246, 188 }, tile = 56 }
local PAVE = { room = "M1_out", mat = 1, px = { 196, 260, 248, 152 }, tile = 36 }
local GRASS = { room = "M3_out", mat = 1, px = { 0, 64, 256, 64 }, tile = 36 }
local SAND = { room = "M1_out", mat = 1, px = { 746, 42, 84, 84 }, tile = 40 }
local STONE = { room = "M1_out", mat = 1, px = { 193, 416, 253, 144 }, tile = 24 }
-- kyogre4 (the reference's LOOK: a PALE crater): a pale cave stone and Phenac's pale paving for the crowns, by reference, tinted
-- pale - soft strata, no red slabs; the lake's rim keeps a warm (reddish) cast
local PALEROCK = { room = "M3_cave_1F_1", mat = 2, px = { 258, 386, 124, 124 }, tile = 40 }   -- pale stone (by reference)
local PALEDUST = { room = "D2_out", mat = 3, px = { 560, 10, 250, 400 }, tile = 60 }
-- kyogre2 (user 2026-12-19: "not every water or dive section should be circular"): THE MERE is ONE outline - bays and
-- headlands, coves and rocky points, an inlet round the island - with the island and the causeways as holes
local LAKE = { { -60, -205 }, { -20, -216 }, { 30, -212 }, { 80, -198 }, { 122, -178 }, { 150, -150 }, { 146, -124 }, { 146, -93 }, { 154, -73 }, { 174, -68 }, { 184, -54 }, { 186, -30 }, { 199, -14 }, { 197, 3 }, { 182, 26 }, { 196, 44 }, { 224, 59 }, { 236, 86 }, { 236, 114 }, { 228, 134 }, { 233, 156 }, { 228, 175 }, { 209, 190 }, { 193, 206 }, { 188, 230 }, { 186, 258 }, { 173, 276 }, { 155, 280 }, { 146, 294 }, { 134, 315 }, { 115, 324 }, { 93, 336 }, { 76, 362 }, { 51, 362 }, { 23, 362 }, { -3, 352 }, { -30, 355 }, { -49, 333 }, { -66, 298 }, { -82, 288 }, { -104, 291 }, { -131, 301 }, { -150, 300 }, { -164, 286 }, { -187, 283 }, { -210, 269 }, { -223, 246 }, { -217, 223 }, { -222, 207 }, { -235, 190 }, { -236, 168 }, { -220, 137 }, { -218, 109 }, { -212, 87 }, { -193, 66 }, { -191, 47 }, { -202, 24 }, { -225, -6 }, { -236, -30 }, { -221, -49 }, { -217, -76 }, { -197, -88 }, { -166, -91 }, { -154, -100 }, { -150, -120 }, { -152, -150 }, { -126, -178 }, { -96, -198 } }
-- kyogre4: the island widened (the TIDE SHRINE a large dominant building on its own plaza, the user's reference)
local ISLAND = { { 96, -100 }, { 86, -60 }, { 60, -38 }, { 24, -30 }, { -24, -30 }, { -60, -38 }, { -86, -60 }, { -96, -100 }, { -88, -142 }, { -62, -176 }, { -24, -192 }, { 24, -192 }, { 62, -176 }, { 88, -142 } }
local HOLES = { ISLAND, { { -252, -114 }, { -80, -114 }, { -80, -86 }, { -252, -86 } }, { { 80, -114 }, { 252, -114 }, { 252, -86 }, { 80, -86 } } }
-- kyogre3: a truly irregular dark patch (round 2's nine points made a near circle - "still reads as a round ring" in the
-- overhead): a lobed, leaning shape - a long west tongue, a bite out of its north side, a knuckle to the south-east
local DEEP = { { -66, 262 }, { -44, 246 }, { -18, 252 }, { -2, 236 }, { 22, 230 }, { 44, 242 }, { 50, 262 }, { 64, 276 }, { 54, 294 }, { 30, 296 },
  { 18, 314 }, { -8, 306 }, { -30, 296 }, { -54, 290 }, { -74, 278 } }
local WATER = { "mere" }
-- mereground (user 2026-12-31: "Make the ground textures and paths in hollowmere look better please"): the town's ways, painted by
-- ground/GroundPaint (one picture for the whole ground). The west side's list is laid on the east side too, a little moved
local PAINT = { seed = 3, shoreH = 2, paths = {}, areas = {}, planks = {
  { -168, -101, 90, 9.3, 15 }, { 206, -98, 84, 12.4, 13 }, { 262, -30, 12, 9.3, 14 }, { -40, -240, 96, 9.3, 14 }, { 92, -304, 4, 9.3, 13 } } }
do
  -- (every way was routed over the room's own collision, houses and pieces included: feet made these, they go round things)
  PAINT.paths = {
    -- the west side: the causeway; round the houses, across the fountain's plaza, up to the terrace; to the banks
    { main = true, w = 19, pts = { { -84, -100 }, { -150, -101 }, { -206, -101 }, { -230, -98 } } },
    { main = true, w = 16, pts = { { -230, -98 }, { -230, -68 }, { -234, -52 }, { -242, -40 }, { -258, -34 }, { -282, -34 }, { -301, -41 }, { -315, -55 }, { -321, -70 }, { -319, -86 }, { -330, -94 }, { -364, -94 } } },
    { w = 13, pts = { { -264, -34 }, { -249, -24 }, { -239, -4 }, { -238, 12 }, { -250, 30 } } },
    { w = 13, pts = { { -318, -86 }, { -304, -108 }, { -288, -136 }, { -284, -166 }, { -266, -188 }, { -232, -208 }, { -206, -232 }, { -148, -240 } } },
    { w = 14, pts = { { -380, -190 }, { -370, -172 }, { -365, -137 }, { -363, -63 }, { -367, -21 }, { -382, -4 } } },
    { w = 14, pts = { { -381, -186 }, { -382, -229 }, { -372, -248 }, { -352, -260 }, { -323, -272 }, { -285, -284 }, { -261, -294 }, { -244, -304 }, { -190, -305 }, { -157, -300 }, { -140, -289 }, { -88, -286 }, { -46, -298 }, { 0, -302 } } },
    { w = 13, pts = { { -278, -288 }, { -275, -320 }, { -285, -340 }, { -286, -370 }, { -280, -390 }, { -280, -426 }, { -293, -439 }, { -326, -442 } } },
    { w = 11, pts = { { -285, -340 }, { -298, -356 }, { -330, -362 } } },
    { w = 10, pts = { { -364, -62 }, { -392, -60 } } }, { w = 10, pts = { { -366, -138 }, { -392, -140 } } },
    { w = 13, pts = { { 0, -390 }, { -50, -394 }, { -94, -396 } } },
    { kind = "trail", w = 10, pts = { { -250, 28 }, { -259, 87 }, { -262, 157 }, { -259, 207 }, { -249, 242 }, { -234, 264 }, { -210, 292 }, { -183, 315 }, { -151, 330 }, { -90, 340 } } },
    { kind = "trail", w = 8, pts = { { -262, 130 }, { -247, 130 }, { -234, 138 } } }, { kind = "trail", w = 8, pts = { { -211, 287 }, { -194, 284 } } },
    -- the east side: the causeway, the plaza, the terrace; the way under the cliff to the north shore; to the banks
    { main = true, w = 19, pts = { { 84, -100 }, { 150, -99 }, { 206, -101 }, { 246, -99 }, { 290, -96 }, { 334, -95 }, { 364, -94 } } },
    { main = true, w = 16, pts = { { 284, -100 }, { 272, -136 }, { 262, -168 }, { 250, -192 }, { 226, -216 }, { 204, -234 }, { 120, -239 }, { 0, -238 } } },
    { w = 14, pts = { { 270, -60 }, { 266, -28 }, { 252, -21 }, { 240, -9 }, { 238, 4 }, { 246, 24 } } },
    { w = 14, pts = { { 380, -190 }, { 369, -172 }, { 367, -140 }, { 362, -108 }, { 362, -64 }, { 367, -37 }, { 380, -18 }, { 380, -4 } } },
    { w = 14, pts = { { 379, -186 }, { 378, -229 }, { 370, -248 }, { 350, -258 }, { 316, -262 }, { 276, -264 }, { 250, -272 }, { 242, -290 }, { 230, -304 }, { 190, -305 }, { 161, -286 }, { 140, -279 }, { 100, -279 }, { 60, -285 }, { 30, -301 }, { 0, -302 } } },
    { w = 13, pts = { { 242, -290 }, { 246, -318 }, { 260, -334 }, { 272, -344 }, { 272, -368 }, { 280, -390 }, { 284, -424 }, { 296, -438 }, { 330, -450 } } },
    { w = 11, pts = { { 272, -356 }, { 291, -362 }, { 330, -362 } } },
    { w = 10, pts = { { 362, -62 }, { 392, -59 } } }, { w = 10, pts = { { 367, -138 }, { 392, -140 } } },
    { w = 13, pts = { { 0, -390 }, { 38, -394 }, { 59, -386 }, { 94, -390 } } },
    { kind = "trail", w = 10, pts = { { 244, 22 }, { 235, 34 }, { 240, 47 }, { 252, 60 }, { 258, 102 }, { 258, 182 }, { 241, 244 }, { 207, 288 }, { 181, 316 }, { 141, 336 }, { 100, 342 } } },
    { kind = "trail", w = 8, pts = { { 259, 130 }, { 238, 138 } } }, { kind = "trail", w = 8, pts = { { 220, 272 }, { 190, 278 } } },
  }
  local P = PAINT.paths
  P[#P + 1] = { main = true, w = 34, pts = { { 0, -226 }, { 0, -390 } } }                                                               -- the grand stair, up to the great fall
  P[#P + 1] = { main = true, w = 18, pts = { { 0, -390 }, { 0, -470 } } }
  P[#P + 1] = { main = true, w = 20, pts = { { -84, -100 }, { -76, -66 }, { -46, -48 }, { 0, -44 }, { 46, -48 }, { 76, -66 }, { 84, -100 } } }   -- round the shrine's foot
  P[#P + 1] = { w = 14, pts = { { -84, -100 }, { -76, -140 }, { -48, -172 }, { 0, -182 }, { 48, -172 }, { 76, -140 }, { 84, -100 } } }
  PAINT.steps = { { { 214, 44 }, { 220, 20 }, { 214, -14 }, { 222, -42 }, { 230, -62 } }, { { 236, 66 }, { 224, 84 }, { 214, 108 } }, { { -60, -212 }, { -96, -206 }, { -140, -196 }, { -176, -186 }, { -200, -168 } },
    { { 190, -168 }, { 166, -188 }, { 132, -202 }, { 90, -212 } }, { { -224, 40 }, { -216, 66 }, { -222, 100 }, { -210, 132 } }, { { 0, 346 }, { 34, 340 }, { 74, 334 }, { 108, 322 } } }
  PAINT.areas[1] = { pts = { { 238, -112 }, { 262, -124 }, { 292, -122 }, { 308, -104 }, { 306, -76 }, { 290, -52 }, { 262, -48 }, { 242, -66 } } }      -- the east plaza
  PAINT.areas[2] = { pts = { { -298, -36 }, { -312, -44 }, { -322, -64 }, { -322, -96 }, { -304, -90 }, { -298, -64 }, { -286, -44 } } }                     -- the fountain's side
  PAINT.areas[3] = { pts = { { -48, -286 }, { -40, -318 }, { 40, -318 }, { 50, -286 }, { 30, -276 }, { -30, -276 } } }                                 -- before the stores
end
return {
  kind = "room",
  id = "plus:hollowmere",
  base = "M1_houseA_1F",
  title = "HOLLOWMERE",
  townMap = { near = "plus:driftwood_town", at = { 232, 200 }, entry = 1, fly = true, blurb = "mapmarks.hollowmere", visitedIf = { flag = "lq05.mere" } }, -- mapmarks1: FLY only (no road; walking out needs DIVE) - lands on the east plaza by the POKeMON CENTER, never in the water
  outdoors = true,
  exitMarks = true,
  -- 1 = the east plaza (a fall-back); 2 = surfaced in the mere's dark south water (over its DIVE patch, riding);
  -- 3 / 4 = out of the MERE HOUSE / the MERE STORES (assets/Buildings door `back`)
  entries = { { 262, 6, 30, 270 }, { 0, 0, 270, 180 }, { 262, 6, -120, 270 }, { 262, 6, -30, 270 }, { 66, 6, -124, 90 }, { 0, 56, -426, 0 } }, -- kyogre3: 6 = out of the CHOIR CAVE
  ground = {
    kind = "canyon", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -440, z0 = -500, x1 = 440, z1 = 390, -- kyogre3: z0 -460 -> -500 (the slot behind the great fall)
    wallH = -2,
    paint = PAINT, -- mereground
    dress = { floor = PAVE, wall = PALEROCK, trim = PALEROCK, plate = PAVE }, -- kyogre4: pale
    -- the ground's own pictures (polish/PolishTerrain soft patches, each kept to its tier): GRASSY banks and gardens, the
    -- SAND of the mere's shore, WHITE STONE on the plazas, the island and the terraces' walks
    polish = {
      faces = false, fit = true,
      surfaces = { grass = GRASS, sand = SAND, stone = STONE },
      patches = {
        { x = -270, z = 210, r = 64, s = "grass", y = 3 }, { x = -240, z = 296, r = 50, s = "grass", y = 3 }, { x = -292, z = 110, r = 44, s = "grass", y = 3 }, { x = -300, z = 40, r = 30, s = "grass", y = 3 },
        { x = 270, z = 210, r = 64, s = "grass", y = 3 }, { x = 240, z = 296, r = 50, s = "grass", y = 3 }, { x = 292, z = 110, r = 44, s = "grass", y = 3 }, { x = 300, z = 40, r = 30, s = "grass", y = 3 },
        { x = -200, z = -50, r = 40, s = "sand", y = 2 }, { x = 200, z = -50, r = 40, s = "sand", y = 2 }, { x = -190, z = 60, r = 34, s = "sand", y = 2 }, { x = 190, z = 60, r = 34, s = "sand", y = 2 },
        { x = -160, z = 190, r = 34, s = "sand", y = 2 }, { x = 160, z = 190, r = 34, s = "sand", y = 2 }, { x = -110, z = 320, r = 30, s = "sand", y = 2 }, { x = 110, z = 320, r = 30, s = "sand", y = 2 },
        { x = -200, z = -190, r = 30, s = "sand", y = 2 }, { x = 200, z = -190, r = 30, s = "sand", y = 2 }, { x = 0, z = -220, r = 24, s = "sand", y = 2 },
        { x = -280, z = -80, r = 64, s = "stone", y = 6 }, { x = 280, z = -80, r = 64, s = "stone", y = 6 }, { x = 0, z = -100, r = 50, s = "stone", y = 6 },
        { x = -120, z = -240, r = 50, s = "stone", y = 6 }, { x = 120, z = -240, r = 50, s = "stone", y = 6 }, { x = 0, z = -300, r = 70, s = "stone", y = 30 },
        { x = 0, z = -390, r = 60, s = "stone", y = 56 },
        { x = -380, z = 20, r = 34, s = "grass", y = 24 }, { x = 380, z = 20, r = 34, s = "grass", y = 24 }, { x = -390, z = -180, r = 26, s = "grass", y = 24 }, { x = 390, z = -180, r = 26, s = "grass", y = 24 },
        { x = -300, z = -320, r = 40, s = "grass", y = 48 }, { x = 300, z = -320, r = 40, s = "grass", y = 48 }, { x = -60, z = -420, r = 26, s = "grass", y = 56 }, { x = 60, z = -420, r = 26, s = "grass", y = 56 },
        { x = -150, z = -320, r = 30, s = "grass", y = 30 }, { x = 150, z = -320, r = 30, s = "grass", y = 30 },
      },
    },
  },
  ocean = {
    shape = {
      cell = 8,
      fill = 2,   -- (no rock slivers where two areas only touch)
      areas = {
        -- THE SHORE (2): the crater floor round the mere (the mere's own bed is cut from its pools below)
        { "poly", h = 2, pts = { { -150, -220 }, { -60, -236 }, { 60, -236 }, { 150, -220 }, { 210, -150 }, { 236, -40 }, { 240, 80 }, { 222, 200 },
          { 176, 290 }, { 100, 346 }, { 0, 364 }, { -100, 346 }, { -176, 290 }, { -222, 200 }, { -240, 80 }, { -236, -40 }, { -210, -150 } } },
        -- the GRASSY BANKS (3) on the south-west / south-east shores
        { "poly", h = 3, pts = { { -240, 20 }, { -238, 140 }, { -214, 240 }, { -170, 310 }, { -110, 354 }, { -200, 366 }, { -292, 300 }, { -322, 180 }, { -326, 40 }, { -300, 10 } } },
        { "poly", h = 3, pts = { { 240, 20 }, { 238, 140 }, { 214, 240 }, { 170, 310 }, { 110, 354 }, { 200, 366 }, { 292, 300 }, { 322, 180 }, { 326, 40 }, { 300, 10 } } },
        -- THE WEST / EAST TERRACES (24) behind the plazas
        { "poly", h = 24, pts = { { -300, 10 }, { -340, 60 }, { -420, 40 }, { -425, -120 }, { -400, -200 }, { -330, -210 }, { -320, -150 }, { -330, -40 } } },
        { "poly", h = 24, pts = { { 300, 10 }, { 340, 60 }, { 420, 40 }, { 425, -120 }, { 400, -200 }, { 330, -210 }, { 320, -150 }, { 330, -40 } } },
        -- THE WEST / EAST PLAZAS (6): white stone where the causeways land
        { "poly", h = 6, pts = { { -236, -160 }, { -236, 10 }, { -300, 10 }, { -330, -40 }, { -320, -150 }, { -270, -190 } } },
        { "poly", h = 6, pts = { { 236, -160 }, { 236, 10 }, { 300, 10 }, { 330, -40 }, { 320, -150 }, { 270, -190 } } },
        -- THE NORTH TERRACE (30) and THE ARCHIVE TERRACE (56) at the top
        { "poly", h = 30, pts = { { -200, -262 }, { -210, -300 }, { -190, -340 }, { -120, -352 }, { 0, -356 }, { 120, -352 }, { 190, -340 }, { 210, -300 }, { 200, -262 } } },
        { "poly", h = 56, pts = { { -130, -350 }, { -60, -344 }, { 0, -346 }, { 60, -344 }, { 130, -350 }, { 140, -400 }, { 60, -440 }, { -60, -440 }, { -140, -400 } } },
        { "path", h = 56, w = 30, pts = { { 0, -436 }, { 0, -474 } } }, -- kyogre3: THE SLOT behind the great fall (the way into the CHOIR CAVE)
        -- kyogre4: THE HIGH QUARTERS (72) above the NW / NE terraces, cut back into the crater wall (more of the white town
        -- stacked up the walls, the reference's upper streets)
        { "poly", h = 72, pts = { { -420, -404 }, { -250, -404 }, { -226, -436 }, { -250, -484 }, { -400, -488 }, { -432, -456 } } },
        { "poly", h = 72, pts = { { 420, -404 }, { 250, -404 }, { 226, -436 }, { 250, -484 }, { 400, -488 }, { 432, -456 } } },
        -- THE NW / NE TERRACES (48)
        { "poly", h = 48, pts = { { -400, -200 }, { -330, -210 }, { -270, -228 }, { -220, -270 }, { -206, -340 }, { -260, -400 }, { -380, -380 }, { -425, -300 } } },
        { "poly", h = 48, pts = { { 400, -200 }, { 330, -210 }, { 270, -228 }, { 220, -270 }, { 206, -340 }, { 260, -400 }, { 380, -380 }, { 425, -300 } } },
        -- THE MERE's bed (0): its outline (the shore drops to the water as a low ledge of rock)
        { "poly", h = 0, pts = LAKE },
        -- THE NORTH SHORE (6) under the north terrace, and its walks round to the plazas
        { "poly", h = 6, pts = { { -200, -262 }, { 200, -262 }, { 206, -230 }, { 150, -214 }, { 60, -224 }, { 0, -228 }, { -60, -224 }, { -150, -214 }, { -206, -230 } } },
        { "path", h = 6, w = 26, pts = { { -200, -240 }, { -262, -180 } } },
        { "path", h = 6, w = 26, pts = { { 200, -240 }, { 262, -180 } } },
        -- THE SHRINE ISLAND (6) and its CAUSEWAYS to the west and east plazas
        { "poly", h = 6, pts = ISLAND },
        { "path", h = 6, w = 24, pts = { { -84, -100 }, { -246, -100 } } },
        { "path", h = 6, w = 24, pts = { { 84, -100 }, { 246, -100 } } },
        -- the homes' yards dug into the walls
        { "disc", -392, -60, 28, h = 24 }, { "disc", -390, -140, 26, h = 24 }, { "disc", 392, -60, 28, h = 24 }, { "disc", 390, -140, 26, h = 24 },
        { "disc", -330, -372, 26, h = 48 }, { "disc", 330, -372, 26, h = 48 }, { "disc", -100, -408, 24, h = 56 }, { "disc", 100, -408, 24, h = 56 },
        -- rocky ISLETS in the mere (a wall to a surfer)
        { "disc", -70, 190, 12, h = 8 }, { "disc", 92, 226, 10, h = 8 },
        -- rock teeth at the rim
        { "cut", -330, 260, 20 }, { "cut", 330, 260, 20 },
      },
      ramps = {
        { -350, -110, -310, -80, 24, 6, axis = "x" },      -- west plaza -> west terrace
        { 310, -110, 350, -80, 6, 24, axis = "x" },        -- east plaza -> east terrace
        { -400, -236, -360, -186, 48, 24, axis = "z" },    -- west terrace -> NW terrace
        { 360, -236, 400, -186, 48, 24, axis = "z" },      -- east terrace -> NE terrace
        { -30, -290, 30, -240, 30, 6, axis = "z" },        -- the north shore -> the north terrace (the grand stair)
        { -30, -372, 30, -322, 56, 30, axis = "z" },       -- the north terrace -> the archive terrace
        { -240, -320, -190, -290, 48, 30, axis = "x" },    -- the north terrace -> the NW terrace
        { 190, -320, 240, -290, 30, 48, axis = "x" },      -- the north terrace -> the NE terrace
        { -296, -428, -264, -392, 72, 48, axis = "z" },    -- kyogre4: the NW terrace -> the NW high quarter
        { 264, -428, 296, -392, 72, 48, axis = "z" },      -- kyogre4: the NE terrace -> the NE high quarter
      },
      -- kyogre5 (coordinator: "crumpled, folded tan slabs flapping outward around the rim"): ONE smooth rounded pale rim - no
      -- overhang (over 0), a gentle wide noise (amp 9 over scale 96: no folds), a broad flat crest band, the grey dust picture
      -- tinted near-white (clean, little mottling), soft strata
      face = { h = 170, over = 0, open = true, back = 30, amp = 9, scale = 96, low = 40, lowCrown = 26, tile = 70, tex = PALEROCK, crownTex = PALEROCK,
        crown = 4, tint = { 214, 222, 244 }, topDark = 0.0, seed = 23, -- (the walls' own crowns almost nil: ocean.rimCap is the rim)
        strata = { period = 30, amp = 0.75, seam = 0.25, wave = 6, warm = { 1.08, 1.04, 0.98 }, cool = { 0.92, 0.95, 1.0 } } },
      ledge = { amp = 3, tex = STONE, tint = { 226, 206, 200 }, strata = { period = 14, amp = 0.4, seam = 0.2, wave = 2 } }, -- kyogre4: pale with a warm (reddish) cast at the edges
    },
    -- kyogre5: THE RIM - one smooth, rounded, pale crater rim over all the rock round the town (OceanLook.rimCap): the walls' tops
    -- at 170, a rounded crest 30 higher 80 u back, the ring's outer flank falling away past the room's bounds
    rimCap = { h = 178, rise = 24, crest = 60, top = 280, hold = 90, out = 260, foot = -12, ellipse = 1.12, step = 8, smooth = 3, ridges = 34, gullyN = 38, sea = { y = -16, r = 6000 }, tint = { 0.93, 0.93, 0.95 } },
    -- the mere breathes with the tunnel (OceanRules.tide): it rises and falls 2.5 u - the TIDE BELL answers at high water
    locks = { { id = "choir_slot", x0 = -16, z0 = -476, x1 = 16, z1 = -452, open = { flag = "lq05.done" }, line = "choir.slot_shut" } }, -- kyogre3: the slot opens with LQ05 done
    tide = { period = 36, amp = 1.0 },   -- kyogre3: +-1.0 round 1.4 (the water between the bed at 0 and the beach at 2)
    -- THE MERE: one surface over its ten pools (OceanLook), the pools' discs hidden
    lake = { water = WATER, y = 1.4, minY = 0.4 },
    boulders = {
      -- the islets' crowns
      { -70, 190, 13, 11, y = 7 }, { -62, 198, 7, 7, y = 12 }, { 92, 226, 11, 9, y = 7 },
      -- rocks round the shore (breaking its line), under the plazas and the causeways
      { -226, -60, 12, 8 }, { 226, -60, 12, 8 }, { -232, 60, 12, 9, y = 3 }, { 232, 60, 12, 9, y = 3 }, { -120, -214, 10, 7 }, { 120, -214, 10, 7 },
      { -150, -124, 9, 6 }, { 150, -124, 9, 6 }, { -60, 352, 10, 6 }, { 60, 352, 10, 6 }, { -186, 290, 12, 8, y = 3 }, { 186, 290, 12, 8, y = 3 },
      { -410, 30, 14, 10, y = 24 }, { 410, 30, 14, 10, y = 24 }, { -390, -340, 12, 9, y = 48 }, { 390, -340, 12, 9, y = 48 },
      { -140, -424, 12, 9, y = 56 }, { 140, -424, 12, 9, y = 56 }, { -300, 330, 16, 12, y = 3 }, { 300, 330, 16, 12, y = 3 },
    },
    falls = {
      { -30, 30, -446, 200, 56, reach = 8 },                                       -- the great fall behind the archive terrace
      { -130, -108, -263, 30, 6, reach = 12 }, { 108, 130, -263, 30, 6, reach = 12 }, -- springs off the north terrace to the north shore
      { -30, -6, -426, 170, 24, axis = "z", dir = 1, reach = 8 },                  -- down the west wall onto the west terrace
      { -30, -6, 426, 170, 24, axis = "z", dir = -1, reach = 8 },                  -- down the east wall
    },
    -- the sky's light through the crater's mouth
    shafts = { { x = 0, z = 200, r = 60, y0 = 1, y1 = 420 }, { x = 0, z = -100, r = 44, y0 = 7, y1 = 420, a = 0.9 },
      { x = -360, z = -60, r = 30, y0 = 25, y1 = 380, a = 0.7 }, { x = 360, z = -60, r = 30, y0 = 25, y1 = 380, a = 0.7 } },
  },
  look = { cam = { dist = 300, pitch = 0.82 } },
  obstacles = {
    -- THE MERE: one outline pool (SURF, encounters; hm/HmSurf outline pools), its surface drawn by OceanLook
    { id = "mere", kind = "water", x = 0, y = 0, z = 80, r = 260, poly = LAKE, holes = HOLES, wild = "dex_post.deep_surf", rate = 0.05 },
    -- the DEEP DARK WATER at the far south: the DIVE down to the Mere Tunnel (and where Wes comes up)
    { id = "mere_deep", kind = "deep", x = 0, y = 0, z = 272, r = 34, poly = DEEP, to = { room = "plus:lq05_grotto", entry = 2 } },
    { id = "mere_sign", kind = "sign", x = 250, y = 6, z = 30, f = 270, look = "hollowmere.sign", piece = "original3.village_sign" },
    { id = "shrine_bell", kind = "sign", x = 0, y = 6, z = -54, f = 0, look = "hollowmere.bell", piece = "desert.stone_b" },
  },
  buildings = {
    -- kyogre4: (MODELS+ r3 white-town kit: domed roof caps and chimneys on the shells, white houses / towers among them)
    -- kyogre4: THE WHITE TOWN stacked up the W / E / N walls and the high quarters (the reference's look): white-stone houses,
    -- towers and domed houses (phenac kit shells; disc domed / sandstone houses by reference in `props`), packed by
    -- kyogre4/tmp/town.lua with every person / door / trigger / find / entry / ramp kept reachable (BFS, the shells' reach)
{ id = "k4_b01", style = "phenac", kit = "shell_tower", w = 26, d = 26, floors = 4, x = 402, y = 72, z = -462, f = 0, door = false, parts = { { piece = "mp_town.balcony", x = 0, y = 28, z = 13, f = 0 }, { piece = "mp_town.flower_box", x = -6, y = 8, z = 13, f = 0 }, { piece = "mp_town2.wall_lamp", x = -7, y = 22, z = 13, f = 0 } } },
    { id = "k4_b02", style = "phenac", kit = "shell_tower", w = 30, d = 30, floors = 3, x = -406, y = 72, z = -446, f = 90, door = false, parts = { { piece = "mp_town.chimney", x = 0, y = 84, z = 0, f = 0 }, { piece = "mp_town.balcony", x = 0, y = 28, z = 15, f = 0 }, { piece = "mp_town.flower_box", x = -7, y = 8, z = 15, f = 0 }, { piece = "mp_town2.awning", x = 6, y = 20, z = 15, f = 0 }, { piece = "mp_town2.wall_lamp", x = -9, y = 22, z = 15, f = 0 } } },
    { id = "k4_b04", style = "phenac", kit = "shell_lhouse", w = 40, d = 34, x = 354, y = 72, z = -462, f = 0, door = false, parts = { { piece = "mp_town.balcony", x = 0, y = 28, z = 17, f = 0 }, { piece = "mp_town.flower_box", x = -10, y = 8, z = 17, f = 0 }, { piece = "mp_town2.wall_lamp", x = -14, y = 22, z = 17, f = 0 } } },
    { id = "k4_b05", style = "phenac", kit = "shell_tower", w = 26, d = 26, floors = 4, x = -390, y = 48, z = -326, f = 90, door = false, parts = { { piece = "mp_town.dome_roof", x = 0, y = 112, z = 0, f = 0, scale = 1.2 }, { piece = "mp_town.balcony", x = 0, y = 28, z = 13, f = 0 }, { piece = "mp_town.flower_box", x = -6, y = 8, z = 13, f = 0 }, { piece = "mp_town2.awning", x = 5, y = 20, z = 13, f = 0 }, { piece = "mp_town2.wall_lamp", x = -7, y = 22, z = 13, f = 0 } } },
    { id = "k4_b06", style = "phenac", kit = "shell_hut", w = 32, d = 26, x = 378, y = 48, z = -342, f = 270, door = false, parts = { { piece = "mp_town2.wall_lamp", x = -10, y = 22, z = 13, f = 0 } } },
    { id = "k4_b08", style = "phenac", kit = "shell_tower", w = 26, d = 26, floors = 4, x = 338, y = 48, z = -342, f = 270, door = false, parts = { { piece = "mp_town.chimney", x = 0, y = 112, z = 0, f = 0 }, { piece = "mp_town.balcony", x = 0, y = 28, z = 13, f = 0 }, { piece = "mp_town.flower_box", x = -6, y = 8, z = 13, f = 0 }, { piece = "mp_town2.awning", x = 5, y = 20, z = 13, f = 0 }, { piece = "mp_town2.wall_lamp", x = -7, y = 22, z = 13, f = 0 } } },
    { id = "k4_b10", style = "phenac", kit = "shell_house", w = 40, d = 32, x = 298, y = 48, z = -334, f = 270, door = false, parts = { { piece = "mp_town.balcony", x = 0, y = 28, z = 16, f = 0 }, { piece = "mp_town.flower_box", x = -10, y = 8, z = 16, f = 0 }, { piece = "mp_town2.wall_lamp", x = -14, y = 22, z = 16, f = 0 } } },
    { id = "k4_b11", style = "phenac", kit = "shell_tower", w = 30, d = 30, floors = 3, x = 346, y = 24, z = 34, f = 270, door = false, parts = { { piece = "mp_town.dome_roof", x = 0, y = 84, z = 0, f = 0, scale = 1.2 }, { piece = "mp_town.balcony", x = 0, y = 28, z = 15, f = 0 }, { piece = "mp_town.flower_box", x = -7, y = 8, z = 15, f = 0 }, { piece = "mp_town2.awning", x = 6, y = 20, z = 15, f = 0 }, { piece = "mp_town2.wall_lamp", x = -9, y = 22, z = 15, f = 0 } } },
    { id = "k4_b12", style = "phenac", kit = "shell_tower", w = 30, d = 30, floors = 3, x = 354, y = 24, z = -6, f = 270, door = false, parts = { { piece = "mp_town.balcony", x = 0, y = 28, z = 15, f = 0 }, { piece = "mp_town.flower_box", x = -7, y = 8, z = 15, f = 0 }, { piece = "mp_town2.wall_lamp", x = -9, y = 22, z = 15, f = 0 } } },
    { id = "k4_b13", style = "phenac", kit = "shell_house", w = 40, d = 32, x = -334, y = 24, z = 10, f = 90, door = false, parts = { { piece = "mp_town.chimney", x = 0, y = 56, z = 0, f = 0 }, { piece = "mp_town.balcony", x = 0, y = 28, z = 16, f = 0 }, { piece = "mp_town.flower_box", x = -10, y = 8, z = 16, f = 0 }, { piece = "mp_town2.awning", x = 8, y = 20, z = 16, f = 0 }, { piece = "mp_town2.wall_lamp", x = -14, y = 22, z = 16, f = 0 } } },
    { id = "k4_b14", style = "phenac", kit = "shell_lhouse", w = 40, d = 34, x = -94, y = 56, z = -374, f = 0, door = false, parts = { { piece = "mp_town.balcony", x = 0, y = 28, z = 17, f = 0 }, { piece = "mp_town.flower_box", x = -10, y = 8, z = 17, f = 0 }, { piece = "mp_town2.wall_lamp", x = -14, y = 22, z = 17, f = 0 } } },
    { id = "k4_b16", style = "phenac", kit = "shell_hut", w = 32, d = 26, x = -262, y = 6, z = -166, f = 90, door = false, parts = { { piece = "mp_town2.wall_lamp", x = -10, y = 22, z = 13, f = 0 } } },
    { id = "k4_b19", style = "phenac", kit = "shell_hut", w = 26, d = 22, x = 410, y = 72, z = -422, f = 270, door = false, parts = { { piece = "mp_town.dome_roof", x = 0, y = 28, z = 0, f = 0, scale = 1.2 }, { piece = "mp_town2.awning", x = 5, y = 20, z = 11, f = 0 }, { piece = "mp_town2.wall_lamp", x = -7, y = 22, z = 11, f = 0 } } },
    { id = "k4_b20", style = "phenac", kit = "shell_tower", w = 22, d = 22, floors = 3, x = -318, y = 72, z = -470, f = 0, door = false, parts = { { piece = "mp_town.balcony", x = 0, y = 28, z = 11, f = 0 }, { piece = "mp_town.flower_box", x = -5, y = 8, z = 11, f = 0 }, { piece = "mp_town2.wall_lamp", x = -5, y = 22, z = 11, f = 0 } } },
    { id = "k4_b21", style = "phenac", kit = "shell_tower", w = 22, d = 22, floors = 3, x = 314, y = 72, z = -470, f = 0, door = false, parts = { { piece = "mp_town.chimney", x = 0, y = 84, z = 0, f = 0 }, { piece = "mp_town.balcony", x = 0, y = 28, z = 11, f = 0 }, { piece = "mp_town.flower_box", x = -5, y = 8, z = 11, f = 0 }, { piece = "mp_town2.awning", x = 4, y = 20, z = 11, f = 0 }, { piece = "mp_town2.wall_lamp", x = -5, y = 22, z = 11, f = 0 } } },
    { id = "k4_b22", style = "phenac", kit = "shell_hut", w = 26, d = 22, x = -286, y = 72, z = -470, f = 0, door = false, parts = { { piece = "mp_town2.wall_lamp", x = -7, y = 22, z = 11, f = 0 } } },
    { id = "k4_b23", style = "phenac", kit = "shell_tower", w = 22, d = 22, floors = 3, x = 282, y = 72, z = -470, f = 0, door = false, parts = { { piece = "mp_town.dome_roof", x = 0, y = 84, z = 0, f = 0, scale = 1.2 }, { piece = "mp_town.balcony", x = 0, y = 28, z = 11, f = 0 }, { piece = "mp_town.flower_box", x = -5, y = 8, z = 11, f = 0 }, { piece = "mp_town2.awning", x = 4, y = 20, z = 11, f = 0 }, { piece = "mp_town2.wall_lamp", x = -5, y = 22, z = 11, f = 0 } } },
    { id = "k4_b24", style = "phenac", kit = "shell_hut", w = 26, d = 22, x = 402, y = 48, z = -302, f = 270, door = false, parts = { { piece = "mp_town2.wall_lamp", x = -7, y = 22, z = 11, f = 0 } } },
    { id = "k4_b25", style = "phenac", kit = "shell_tower", w = 22, d = 22, floors = 3, x = -358, y = 48, z = -294, f = 90, door = false, parts = { { piece = "mp_town.chimney", x = 0, y = 84, z = 0, f = 0 }, { piece = "mp_town.balcony", x = 0, y = 28, z = 11, f = 0 }, { piece = "mp_town.flower_box", x = -5, y = 8, z = 11, f = 0 }, { piece = "mp_town2.awning", x = 4, y = 20, z = 11, f = 0 }, { piece = "mp_town2.wall_lamp", x = -5, y = 22, z = 11, f = 0 } } },
    { id = "k4_b26", style = "phenac", kit = "shell_tower", w = 22, d = 22, floors = 3, x = -310, y = 48, z = -342, f = 90, door = false, parts = { { piece = "mp_town.balcony", x = 0, y = 28, z = 11, f = 0 }, { piece = "mp_town.flower_box", x = -5, y = 8, z = 11, f = 0 }, { piece = "mp_town2.wall_lamp", x = -5, y = 22, z = 11, f = 0 } } },
    { id = "k4_b27", style = "phenac", kit = "shell_hut", w = 26, d = 22, x = 306, y = 48, z = -286, f = 270, door = false, parts = { { piece = "mp_town.dome_roof", x = 0, y = 28, z = 0, f = 0, scale = 1.2 }, { piece = "mp_town2.awning", x = 5, y = 20, z = 11, f = 0 }, { piece = "mp_town2.wall_lamp", x = -7, y = 22, z = 11, f = 0 } } },
    { id = "k4_b28", style = "phenac", kit = "shell_tower", w = 22, d = 22, floors = 3, x = -318, y = 48, z = -238, f = 90, door = false, parts = { { piece = "mp_town.balcony", x = 0, y = 28, z = 11, f = 0 }, { piece = "mp_town.flower_box", x = -5, y = 8, z = 11, f = 0 }, { piece = "mp_town2.wall_lamp", x = -5, y = 22, z = 11, f = 0 } } },
    { id = "k4_b29", style = "phenac", kit = "shell_tower", w = 22, d = 22, floors = 3, x = -342, y = 24, z = 50, f = 90, door = false, parts = { { piece = "mp_town.chimney", x = 0, y = 84, z = 0, f = 0 }, { piece = "mp_town.balcony", x = 0, y = 28, z = 11, f = 0 }, { piece = "mp_town.flower_box", x = -5, y = 8, z = 11, f = 0 }, { piece = "mp_town2.awning", x = 4, y = 20, z = 11, f = 0 }, { piece = "mp_town2.wall_lamp", x = -5, y = 22, z = 11, f = 0 } } },
    { id = "k4_b30", style = "phenac", kit = "shell_hut", w = 26, d = 22, x = -286, y = 48, z = -246, f = 90, door = false, parts = { { piece = "mp_town2.wall_lamp", x = -7, y = 22, z = 11, f = 0 } } },
    { id = "k4_b31", style = "phenac", kit = "shell_hut", w = 26, d = 22, x = 122, y = 56, z = -358, f = 0, door = false, parts = { { piece = "mp_town.dome_roof", x = 0, y = 28, z = 0, f = 0, scale = 1.2 }, { piece = "mp_town2.awning", x = 5, y = 20, z = 11, f = 0 }, { piece = "mp_town2.wall_lamp", x = -7, y = 22, z = 11, f = 0 } } },
    { id = "k4_b34", style = "phenac", kit = "shell_hut", w = 26, d = 22, x = -254, y = 6, z = -70, f = 90, door = false, parts = { { piece = "mp_town2.wall_lamp", x = -7, y = 22, z = 11, f = 0 } } },
    -- kyogre4: (MODELS+ r3 white-town kit: domed roof caps and chimneys on the shells, white houses / towers among them)
    -- kyogre4: THE WHITE TOWN stacked up the W / E / N walls (the reference's look): white-stone houses, towers and domed
    -- houses (phenac kit shells; disc domed / sandstone houses by reference in `props`), packed by kyogre4/tmp/town.lua with
    -- every person / door / trigger / find / entry / ramp kept reachable (BFS)
    -- kyogre5 (user 2026-12-19: "In Hollowmere we should have a POKeMON CENTER that looks like the PHENAC POKeMON CENTER
    -- building, same with the MART"): Phenac's own POKeMON CENTER and MART exteriors (disc pieces by reference, the same
    -- buildings Phenac uses; `shell = false`: no kit shell) on the north terrace, doors facing the camera; their interiors the
    -- + towns' PC / mart rooms (dress "pc" / "mart": the disc's PC atlas by reference), the nurse's heal + PC, the clerk's mart
    {
      id = "mere_house", style = "phenac", shell = false, w = 86, d = 56, x = -110, y = 30, z = -328, f = 0,
      door = { stepIn = true, at = 0, to = { room = "plus:hollowmere_house", entry = 1 }, back = 3, look = { room = "M1_out", set = 1, x = 0, z = 29.4 } }, -- polishA: the PC's own door panel (M1_out set 1, the disc's Phenac PC door at -147, 180.4 = 29.4 u before the piece's centre): it opens
      parts = { { piece = "phenac.pokecenter", x = 0, y = 0, z = 0, f = 0 } },
      interior = {
        room = "plus:hollowmere_house", title = "POKeMON CENTER", w = 140, d = 100, dress = "pc",
        props = { { id = "desk", piece = "interiors.reception_desk", x = -38, y = 0, z = -30, f = 0 }, { id = "pc", piece = "furnish.pc_terminal", x = 50, y = 0, z = -40, f = 0 } },
        npcs = { { id = "mere_nurse", char = 39, x = 0, y = 0, z = -28, f = 0, talk = "hollowmere.rest", name = "hollowmere.nurse_name" } },
      },
    },
    {
      id = "mere_stores", style = "phenac", shell = false, w = 72, d = 80, x = 110, y = 30, z = -330, f = 0, -- (d: the door at the piece's front, 42 u out)
      door = { stepIn = true, at = 23, to = { room = "plus:hollowmere_stores", entry = 1 }, back = 4, look = { room = "M1_out", set = 3, x = 22.2, z = 33.6 } }, -- polishA: the MART tower's own door panel (M1_out set 3, at -96.2, 84.3 in Phenac = 22.2 / 33.6 u off the piece's centre): it opens
      parts = { { piece = "phenac.mart_tower", x = 0, y = 0, z = 0, f = 0 } },
      interior = {
        room = "plus:hollowmere_stores", title = "POKeMON MART", w = 140, d = 100, dress = "mart",
        props = { { id = "counter", piece = "interiors.diner_counter", x = -40, y = 0, z = -30, f = 0 }, { id = "nets", piece = "original2.net_rack", x = -62, y = 0, z = 34, f = 90 } },
        npcs = { { id = "mere_clerk", char = 55, x = 0, y = 0, z = -28, f = 0, talk = "hollowmere.mart", name = "hollowmere.clerk_name" } },
      },
    },
    -- THE TIDE SHRINE on its island (the landmark)
    -- kyogre3 (user: "the middle tall building should be able to be entered"): its door on the east causeway's side
    -- kyogre4: the TIDE SHRINE large and dominant (the reference's big island hall): a four-storey white stepped tower, a dome
    -- on its crown that reads from above, the shrine's bell lamp; the interior (r3) unchanged
    { id = "tide_shrine", style = "phenac", kit = "shell_tower", w = 92, d = 84, floors = 4, setback = 7, x = 0, y = 6, z = -124, f = 90,
      door = { stepIn = true, at = 0, to = { room = "plus:mere_shrine", entry = 1 }, back = 5 },
      parts = { { piece = "phenac.round_house", x = 0, y = 112, z = 0, f = 0, scale = 0.5 } } },
    -- the wardens' homes, each half sunk into the crater wall (its back in the rock, its front on its terrace)
    { id = "w_home1", style = "phenac", kit = "shell_house", x = -405, y = 24, z = -60, f = 90, door = false },
    { id = "w_home2", style = "phenac", kit = "shell_house2", x = -404, y = 24, z = -140, f = 90, door = false },
    { id = "nw_home", style = "phenac", kit = "shell_house", x = -330, y = 48, z = -390, f = 0, door = false },
    { id = "n_archive", style = "phenac", kit = "shell_lhouse", x = -100, y = 56, z = -420, f = 0, door = false },
    { id = "n_home", style = "phenac", kit = "shell_house", x = 100, y = 56, z = -420, f = 0, door = false },
    { id = "ne_home", style = "phenac", kit = "shell_house", x = 330, y = 48, z = -390, f = 0, door = false },
    { id = "e_home1", style = "phenac", kit = "shell_hut", x = 405, y = 24, z = -60, f = 270, door = false },
    { id = "e_home2", style = "phenac", kit = "shell_house2", x = 404, y = 24, z = -140, f = 270, door = false },
  },
  npcs = {
    { id = "lq05k_vask2", char = 29, x = 256, y = 6, z = -62, f = 270, talk = "lq05k.talk_vask2", name = "lq05k.vask_name", -- kyogre3: VASK's MILOTIC owed (the rematch)
      when = { all = { { flag = "lq05.done" }, { flag = "lq05k.key" }, { flag = "shadow.ko_sh100" }, { flag = "shadow.snag_sh100", is = false }, { flag = "shadow.reissued_sh100", is = false } } } },
    { id = "lq05k_isola", char = 75, x = -26, y = 6, z = -56, f = 0, talk = "lq05k.talk_isola", name = "lq05k.isola_name" },
    { id = "sq65_maren", char = 30, x = -26, y = 6, z = -66, f = 30, talk = "sq65.talk_maren", name = "sq65.maren_name" },
    { id = "sq65_toll", char = 29, x = 262, y = 6, z = 0, f = 270, talk = "sq65.talk_toll", name = "sq65.toll_name" },
    { id = "sq64_wren", char = 49, x = 232, y = 6, z = 56, f = 270, --[[ polishA round 2: was -262, 3, 150 (the south-west garden: no walk reaches it); now on the east quay by the way in, among the lamps she lights ]] talk = "sq64.talk_wren", name = "sq64.wren_name" },
    { id = "mere_folk1", char = 29, x = -366, y = 24, z = -96, f = 90, talk = "hollowmere.folk1", name = "hollowmere.folk1_name" },
    { id = "mere_folk2", char = 49, x = 366, y = 24, z = -96, f = 270, talk = "hollowmere.folk2", name = "hollowmere.folk2_name" },
    { id = "mere_folk3", char = 27, x = -300, y = 48, z = -300, f = 60, talk = "hollowmere.folk3", name = "hollowmere.folk3_name" },
    { id = "mere_folk4", char = 30, x = 50, y = 30, z = -300, f = 0, talk = "hollowmere.folk4", name = "hollowmere.folk4_name" },
  },
  triggers = {
    -- HOLLOWMERE REVEALED: on coming up in the dark south water
    -- THE TIDE BELL (the key quest): strike it at high water
    { id = "lq05k_bell", x = 0, y = 6, z = -68, w = 30, d = 10, h = 30, script = "lq05k.bell" },
    { id = "mere_arrive", x = 0, y = 0, z = 262, w = 170, d = 70, h = 40, script = "lq05.arrive_mere", when = { flag = "lq05.mere", is = false } },
  },
  doors = { { id = "to_choir", x = 0, y = 56, z = -468, r = 10, to = { room = "plus:choir_cave", entry = 1 } } }, -- kyogre3: behind the great fall
  props = {
    -- kyogre5: MODELS+ r4 stair flights (mp_town2.stairs, no collision) laid over the north-rising ramps - each on its own walkable ramp
    -- kyogre5: MODELS+ r4's white-town kit part 2 (mp_town2): olive urns, planter beds, market stalls, twin lamp posts in the lanes
    { id = "k5_p02", piece = "mp_town2.planter_bed", x = 10, y = 56, z = -380, f = 0, scale = 1.00 },
    { id = "k5_p04", piece = "mp_town2.planter", x = -280, y = 48, z = -350, f = 0, scale = 1.00 },
    { id = "k5_p09", piece = "mp_town2.stall", x = 300, y = 6, z = -110, f = 270, scale = 1.00 },
    { id = "k5_p13", piece = "mp_town2.lamp_twin", x = 270, y = 6, z = -90, f = 270, scale = 1.00 },
    { id = "k5_p16", piece = "mp_town2.planter", x = -400, y = 48, z = -280, f = 90, scale = 1.00 },
    { id = "k5_p17", piece = "mp_town2.planter_bed", x = 290, y = 48, z = -250, f = 270, scale = 1.00 },
    { id = "k5_p23", piece = "mp_town2.planter_bed", x = -170, y = 30, z = -280, f = 0, scale = 1.00 },
    { id = "k5_p24", piece = "mp_town2.planter", x = 270, y = 48, z = -380, f = 0, scale = 1.00 },
    { id = "k5_p27", piece = "mp_town2.stall", x = -340, y = 24, z = -180, f = 90, scale = 1.00 },
    { id = "k5_p33", piece = "mp_town2.stall", x = -40, y = 30, z = -330, f = 0, scale = 1.00 },
    { id = "k5_p37", piece = "mp_town2.lamp_twin", x = -270, y = 48, z = -380, f = 0, scale = 1.00 },
    { id = "k5_p39", piece = "mp_town2.stall", x = 230, y = 48, z = -340, f = 0, scale = 1.00 },
    -- kyogre5: a DENSER white town - small white houses / towers (MODELS+ mp_town) packed along the terrace edges, narrower lanes
    { id = "k5_d01", piece = "mp_town.white_tower", x = -414, y = 72, z = -414, f = 90, scale = 0.80 },
    { id = "k5_d02", piece = "mp_town.white_tower", x = 378, y = 72, z = -430, f = 270, scale = 0.80 },
    { id = "k5_d03", piece = "mp_town.white_house", x = 346, y = 72, z = -430, f = 0, scale = 0.60 },
    { id = "k5_d04", piece = "mp_town.white_tower", x = 394, y = 24, z = -94, f = 270, scale = 0.80 },
    { id = "k5_d05", piece = "mp_town.white_tower", x = -382, y = 24, z = 42, f = 90, scale = 0.80 },
    { id = "k5_d06", piece = "mp_town.white_house", x = -254, y = 48, z = -358, f = 0, scale = 0.60 },
    { id = "k5_d07", piece = "mp_town.white_tower", x = 354, y = 24, z = -150, f = 270, scale = 0.80 },
    { id = "k5_d08", piece = "mp_town.white_tower", x = 322, y = 48, z = -230, f = 270, scale = 0.80 },
    { id = "k5_d09", piece = "mp_town.white_house", x = 274, y = 48, z = -294, f = 270, scale = 0.60 },
    { id = "k5_d10", piece = "mp_town.white_tower", x = -318, y = 6, z = -46, f = 90, scale = 0.80 },
    { id = "k5_d12", piece = "mp_town.white_house", x = -278, y = 6, z = 2, f = 90, scale = 0.60 },
    -- kyogre4: MODELS+ r3's white houses / towers (original models) in the last gaps
    { id = "k4_w01", piece = "mp_town.white_tower", x = -366, y = 72, z = -438, f = 0, scale = 1.00 },
    -- kyogre4: the GREEN banks south-west / south-east, tree-lined (round bushes as trees + pines, by reference)
{ id = "k4_t01", piece = "mt_battle.bush_b", x = -250, y = 3, z = 80, f = 47, scale = 1.90 },
    { id = "k4_t02", piece = "relic_forest.tree_pine_a", x = 250, y = 3, z = 70, f = 94, scale = 0.55 },
    { id = "k4_t03", piece = "mt_battle.bush_c", x = 230, y = 3, z = 230, f = 141, scale = 1.60 },
    { id = "k4_t04", piece = "mt_battle.bush_d", x = -230, y = 3, z = 220, f = 188, scale = 1.90 },
    { id = "k4_t05", piece = "relic_forest.tree_pine_c", x = 210, y = 3, z = 250, f = 235, scale = 0.55 },
    { id = "k4_t06", piece = "mt_battle.bush_e", x = 310, y = 3, z = 40, f = 282, scale = 1.60 },
    { id = "k4_t07", piece = "mt_battle.bush_a", x = -280, y = 3, z = 80, f = 329, scale = 1.90 },
    { id = "k4_t08", piece = "mt_battle.bush_b", x = 280, y = 3, z = 70, f = 16, scale = 2.20 },
    { id = "k4_t09", piece = "relic_forest.tree_pine_a", x = 250, y = 3, z = 200, f = 63, scale = 0.55 },
    { id = "k4_t10", piece = "mt_battle.bush_c", x = -170, y = 3, z = 310, f = 110, scale = 1.90 },
    { id = "k4_t11", piece = "mt_battle.bush_d", x = -250, y = 3, z = 200, f = 157, scale = 2.20 },
    { id = "k4_t12", piece = "relic_forest.tree_pine_c", x = 200, y = 3, z = 280, f = 204, scale = 0.55 },
    { id = "k4_t13", piece = "mt_battle.bush_e", x = -250, y = 3, z = 110, f = 251, scale = 1.90 },
    { id = "k4_t14", piece = "mt_battle.bush_a", x = 250, y = 3, z = 100, f = 298, scale = 2.20 },
    { id = "k4_t15", piece = "mt_battle.bush_b", x = -320, y = 3, z = 90, f = 345, scale = 1.60 },
    { id = "k4_t16", piece = "relic_forest.tree_pine_a", x = 180, y = 3, z = 300, f = 32, scale = 0.55 },
    { id = "k4_t17", piece = "mt_battle.bush_c", x = 310, y = 3, z = 70, f = 79, scale = 2.20 },
    { id = "k4_t18", piece = "mt_battle.bush_d", x = -200, y = 3, z = 300, f = 126, scale = 1.60 },
    { id = "k4_t19", piece = "relic_forest.tree_pine_c", x = 250, y = 3, z = 170, f = 173, scale = 0.55 },
    { id = "k4_t20", piece = "mt_battle.bush_e", x = -300, y = 3, z = 60, f = 220, scale = 2.20 },
    { id = "k4_t21", piece = "mt_battle.bush_a", x = 240, y = 3, z = 130, f = 267, scale = 1.60 },
    { id = "k4_t22", piece = "mt_battle.bush_b", x = 280, y = 3, z = 140, f = 314, scale = 1.90 },
    { id = "k4_t23", piece = "relic_forest.tree_pine_a", x = 220, y = 3, z = 300, f = 1, scale = 0.55 },
    { id = "k4_t24", piece = "mt_battle.bush_c", x = -230, y = 3, z = 300, f = 48, scale = 1.60 },
    -- kyogre4: the white town's white houses (MODELS+ r3 mp_town, original) and domed houses (disc pieces by reference)
    { id = "k4_h03", piece = "mp_town.white_house", x = -358, y = 72, z = -462, f = 0, scale = 1.00 },
    { id = "k4_h07", piece = "mp_town.white_house", x = -350, y = 48, z = -334, f = 90, scale = 1.00 },
    { id = "k4_h09", piece = "mp_town.white_house", x = 346, y = 48, z = -302, f = 270, scale = 1.00 },
    { id = "k4_h33", piece = "phenac.round_house", x = -262, y = 6, z = -110, f = 90, scale = 0.30 },
    -- kyogre4: the GREEN banks south-west / south-east, tree-lined (round bushes as trees + pines, by reference)
    -- kyogre4: the white town's domed and sandstone houses (disc pieces by reference)
    -- kyogre3: NIGHT LIGHT POOLS (round 2: "very dark at night in the overhead") - lantern posts along the banks, terraces and walks;
    -- lights/NightLights lights them after dusk (its emitters: the room's lamp pieces)
    { id = "k3_lamp1", piece = "original3.lantern_post", x = 285, y = 3, z = 110, f = 0, scale = 0.9 },
    { id = "k3_lamp2", piece = "original3.lantern_post", x = -285, y = 3, z = 110, f = 0, scale = 0.9 },
    { id = "k3_lamp3", piece = "original3.lantern_post", x = 250, y = 3, z = 250, f = 0, scale = 0.9 },
    { id = "k3_lamp4", piece = "original3.lantern_post", x = -250, y = 3, z = 250, f = 0, scale = 0.9 },
    { id = "k3_lamp5", piece = "original3.lantern_post", x = 170, y = 3, z = 340, f = 0, scale = 0.9 },
    { id = "k3_lamp6", piece = "original3.lantern_post", x = -170, y = 3, z = 340, f = 0, scale = 0.9 },
    { id = "k3_lamp7", piece = "original3.lantern_post", x = 176, y = 30, z = -296, f = 0, scale = 0.9 },
    { id = "k3_lamp8", piece = "original3.lantern_post", x = -172, y = 30, z = -292, f = 0, scale = 0.9 },
    { id = "k3_lamp9", piece = "original3.lantern_post", x = 316, y = 48, z = -262, f = 0, scale = 0.9 },
    { id = "k3_lamp10", piece = "original3.lantern_post", x = -316, y = 48, z = -262, f = 0, scale = 0.9 },
    { id = "k3_lamp11", piece = "original3.lantern_post", x = 96, y = 56, z = -362, f = 0, scale = 0.9 },
    { id = "k3_lamp12", piece = "original3.lantern_post", x = -60, y = 56, z = -372, f = 0, scale = 0.9 },
    { id = "k3_lamp13", piece = "original3.lantern_post", x = 380, y = 24, z = -20, f = 0, scale = 0.9 },
    { id = "k3_lamp14", piece = "original3.lantern_post", x = -380, y = 24, z = -20, f = 0, scale = 0.9 },
    { id = "k3_lamp15", piece = "original3.lantern_post", x = 150, y = 6, z = -236, f = 0, scale = 0.9 },
    { id = "k3_lamp16", piece = "original3.lantern_post", x = -150, y = 6, z = -236, f = 0, scale = 0.9 },
    { id = "k3_lamp17", piece = "original3.lantern_post", x = 280, y = 3, z = 40, f = 0, scale = 0.9 },
    { id = "k3_lamp18", piece = "original3.lantern_post", x = -280, y = 3, z = 40, f = 0, scale = 0.9 },
    -- THE SOUTH-WEST / SOUTH-EAST BANKS: trees and bushes along the grass, moored boats, benches, lamps
    { id = "sw_tree1", piece = "relic_forest.tree_pine_a", x = -270, y = 3, z = 220, f = 0, scale = 0.62 },
    { id = "sw_tree2", piece = "relic_forest.tree_pine_b", x = -240, y = 3, z = 270, f = 40, scale = 0.58 },
    { id = "sw_tree3", piece = "relic_forest.tree_pine_a", x = -296, y = 3, z = 110, f = 80, scale = 0.6 },
    { id = "sw_tree4", piece = "relic_forest.tree_pine_b", x = -196, y = 3, z = 330, f = 10, scale = 0.55 },
    { id = "sw_bush1", piece = "mt_battle.bush_a", x = -250, y = 3, z = 190, f = 0, solid = false },
    { id = "sw_bush2", piece = "mt_battle.bush_c", x = -220, y = 3, z = 300, f = 0, solid = false },
    { id = "sw_bush3", piece = "mt_battle.bush_a", x = -282, y = 3, z = 60, f = 0, solid = false },
    { id = "sw_flowers", piece = "mt_battle.flower_pink", x = -262, y = 3, z = 120, f = 0, solid = false },
    { id = "sw_bench", piece = "original2.stone_bench", x = -276, y = 3, z = 170, f = 90 },
    { id = "sw_lamp", piece = "original3.lantern_post", x = -248, y = 3, z = 40, f = 0 },
    { id = "sw_boat", seat = false, piece = "original2.rowboat", x = -196, y = 0, z = 200, f = 70, solid = false },
    { id = "se_tree1", piece = "relic_forest.tree_pine_b", x = 270, y = 3, z = 220, f = 0, scale = 0.62 },
    { id = "se_tree2", piece = "relic_forest.tree_pine_a", x = 240, y = 3, z = 270, f = 40, scale = 0.58 },
    { id = "se_tree3", piece = "relic_forest.tree_pine_b", x = 296, y = 3, z = 110, f = 80, scale = 0.6 },
    { id = "se_tree4", piece = "relic_forest.tree_pine_a", x = 196, y = 3, z = 330, f = 10, scale = 0.55 },
    { id = "se_bush1", piece = "mt_battle.bush_c", x = 250, y = 3, z = 190, f = 0, solid = false },
    { id = "se_bush2", piece = "mt_battle.bush_a", x = 220, y = 3, z = 300, f = 0, solid = false },
    { id = "se_flowers", piece = "mt_battle.flower_orange", x = 262, y = 3, z = 120, f = 0, solid = false },
    { id = "se_bench", piece = "original2.stone_bench", x = 276, y = 3, z = 170, f = 270 },
    { id = "se_lamp", piece = "original3.lantern_post", x = 248, y = 3, z = 40, f = 0 },
    { id = "se_boat", seat = false, piece = "original2.rowboat", x = 196, y = 0, z = 200, f = 290, solid = false },
    -- THE CAUSEWAYS: lamps along both, bollards at the plaza ends
    { id = "cw_lamp1", piece = "original3.harbour_lamp", x = -110, y = 6, z = -88, f = 0 },
    { id = "cw_lamp2", piece = "original3.harbour_lamp", x = -190, y = 6, z = -112, f = 0 },
    { id = "ce_lamp1", piece = "original3.harbour_lamp", x = 110, y = 6, z = -88, f = 0 },
    { id = "ce_lamp2", piece = "original3.harbour_lamp", x = 190, y = 6, z = -112, f = 0 },
    { id = "cw_bollard", piece = "original2.bollard", x = -232, y = 6, z = -86, f = 0 },
    { id = "ce_bollard", piece = "original2.bollard", x = 232, y = 6, z = -86, f = 0 },
    -- THE TIDE SHRINE on its island: a ring of columns, the stone arch over the way in, lanterns, trees, the bell's lamp
    { id = "s_col1", piece = "original3.ruin_column", x = -60, y = 6, z = -56, f = 0, scale = 0.85 },
    { id = "s_col2", piece = "original3.ruin_column", x = 60, y = 6, z = -56, f = 0, scale = 0.85 },
    { id = "s_col3", piece = "original3.ruin_column", x = -56, y = 6, z = -168, f = 0, scale = 0.9 },
    { id = "s_col4", piece = "original3.ruin_column", x = 56, y = 6, z = -168, f = 0, scale = 0.9 },
    { id = "s_col5", piece = "original3.ruin_column", x = -16, y = 6, z = -60, f = 0 },
    { id = "s_col6", piece = "original3.ruin_column", x = 16, y = 6, z = -60, f = 0 },
    { id = "s_lintel", piece = "phenac.wall_block", x = 0, y = 38, z = -60, f = 0, solid = false, scale = 0.9 },
    { id = "s_bell", piece = "lights.glass_lamp", x = 0, y = 24, z = -56, f = 0, solid = false, scale = 1.3 },
    { id = "s_lamp1", piece = "original3.lantern_post", x = -40, y = 6, z = -52, f = 0 },
    { id = "s_lamp2", piece = "original3.lantern_post", x = 40, y = 6, z = -52, f = 0 },
    { id = "s_tree1", piece = "phenac.palm", x = -74, y = 6, z = -128, f = 0, scale = 1.0 },
    { id = "s_tree2", piece = "phenac.palm", x = 74, y = 6, z = -150, f = 0, scale = 1.0 },
    { id = "s_flowers1", piece = "mt_battle.flower_pink", x = -70, y = 6, z = -104, f = 0, solid = false },
    { id = "s_flowers2", piece = "mt_battle.flower_orange", x = 70, y = 6, z = -84, f = 0, solid = false },
    -- THE WEST PLAZA (white stone): the wardens' notice, a fountain, planters, benches, lamps
    { id = "wp_fountain", piece = "phenac.fountain", x = -280, y = 6, z = -60, f = 0, scale = 0.6 },
    { id = "wp_plant1", piece = "phenac.planter_round", x = -252, y = 6, z = -140, f = 0 },
    { id = "wp_plant2", piece = "phenac.planter_round", x = -252, y = 6, z = -14, f = 0 },
    { id = "wp_bench", piece = "original2.stone_bench", x = -300, y = 6, z = -14, f = 90 },
    { id = "wp_lamp1", piece = "original3.lantern_post", x = -244, y = 6, z = -40, f = 0 },
    { id = "wp_lamp2", piece = "original3.lantern_post", x = -300, y = 6, z = -150, f = 0 },
    { id = "wp_stall", piece = "original2.market_stall", x = -290, y = 6, z = -110, f = 90 },
    { id = "wp_crates", piece = "original2.fish_crates", x = -312, y = 6, z = -70, f = 90 },
    -- THE EAST PLAZA: the shops' forecourt
    { id = "ep_plant1", piece = "phenac.planter_round", x = 252, y = 6, z = -160, f = 0 },
    { id = "ep_lamp1", piece = "original3.lantern_post", x = 244, y = 6, z = -40, f = 0 },
    { id = "ep_lamp2", piece = "original3.lantern_post", x = 300, y = 6, z = 4, f = 0 },
    { id = "ep_bench", piece = "original2.stone_bench", x = 268, y = 6, z = -170, f = 0 },
    { id = "ep_mail", piece = "original2.mailbox_post", x = 248, y = 6, z = -4, f = 0 },
    { id = "ep_crates", piece = "original2.produce_crates", x = 316, y = 6, z = -80, f = 270 },
    -- THE NORTH SHORE: the old wardens' grotto gate in the rock, the stair's lamps
    { id = "ns_gate", piece = "desert.rock_arch", x = -120, y = 6, z = -246, f = 0, scale = 0.8 },
    { id = "ns_lamp1", piece = "original3.lantern_post", x = -40, y = 6, z = -232, f = 0 },
    { id = "ns_lamp2", piece = "original3.lantern_post", x = 40, y = 6, z = -232, f = 0 },
    { id = "ns_fern1", piece = "mt_battle.fern_cluster_a", x = -170, y = 6, z = -244, f = 0, solid = false },
    { id = "ns_fern2", piece = "mt_battle.fern_cluster_b", x = 170, y = 6, z = -244, f = 0, solid = false },
    -- THE WEST / EAST TERRACES: the homes' yards
    { id = "w_line", piece = "original3.laundry_line", x = -362, y = 24, z = -20, f = 90, solid = false },
    { id = "w_bench", piece = "original3.workbench", x = -370, y = 24, z = 20, f = 90 },
    { id = "w_tank", piece = "original2.roof_tank", x = -372, y = 24, z = -180, f = 0 },
    { id = "w_flowers", piece = "mt_battle.flower_pink", x = -346, y = 24, z = -112, f = 0, solid = false },
    { id = "w_lamp", piece = "original3.lantern_post", x = -342, y = 24, z = -40, f = 0 },
    { id = "w_tree", piece = "phenac.palm", x = -400, y = 24, z = 20, f = 0, scale = 1.0 },
    { id = "e_line", piece = "original3.laundry_line", x = 362, y = 24, z = -20, f = 270, solid = false },
    { id = "e_crates", piece = "original2.fish_crates", x = 370, y = 24, z = 20, f = 0 },
    { id = "e_tank", piece = "original2.roof_tank", x = 372, y = 24, z = -180, f = 0 },
    { id = "e_flowers", piece = "mt_battle.flower_orange", x = 346, y = 24, z = -112, f = 0, solid = false },
    { id = "e_lamp", piece = "original3.lantern_post", x = 342, y = 24, z = -40, f = 0 },
    { id = "e_tree", piece = "phenac.palm", x = 400, y = 24, z = 20, f = 0, scale = 1.0 },
    -- THE NW / NE TERRACES
    { id = "nw_flowers", piece = "mt_battle.flower_pink", x = -300, y = 48, z = -260, f = 0, solid = false },
    { id = "nw_lamp", piece = "original3.lantern_post", x = -260, y = 48, z = -250, f = 0 },
    { id = "nw_tree", piece = "relic_forest.tree_pine_b", x = -380, y = 48, z = -300, f = 0, scale = 0.5 },
    { id = "nw_bench", piece = "original2.stone_bench", x = -250, y = 48, z = -330, f = 60 },
    { id = "ne_flowers", piece = "mt_battle.flower_orange", x = 300, y = 48, z = -260, f = 0, solid = false },
    { id = "ne_lamp", piece = "original3.lantern_post", x = 260, y = 48, z = -250, f = 0 },
    { id = "ne_tree", piece = "relic_forest.tree_pine_a", x = 380, y = 48, z = -300, f = 0, scale = 0.5 },
    { id = "ne_line", piece = "original3.laundry_line", x = 300, y = 48, z = -330, f = 0, solid = false, scale = 0.8 },
    -- THE NORTH TERRACE and THE ARCHIVE TERRACE
    { id = "n_lamp1", piece = "original3.lantern_post", x = -50, y = 30, z = -280, f = 0 },
    { id = "n_lamp2", piece = "original3.lantern_post", x = 50, y = 30, z = -280, f = 0 },
    { id = "a_lamp1", piece = "original3.lantern_post", x = -40, y = 56, z = -370, f = 0 },
    { id = "a_lamp2", piece = "original3.lantern_post", x = 40, y = 56, z = -370, f = 0 },
    { id = "a_tree1", piece = "relic_forest.tree_pine_a", x = -40, y = 56, z = -420, f = 0, scale = 0.55 },
    { id = "a_tree2", piece = "relic_forest.tree_pine_b", x = 40, y = 56, z = -420, f = 0, scale = 0.55 },
    { id = "a_flowers", piece = "mt_battle.flower_orange", x = 0, y = 56, z = -400, f = 0, solid = false },
    -- kyogre3 (user 2026-12-19: "hollowmere needs more palm trees"): the disc's palm (phenac.palm, its leaves on) by reference,
    -- clustered along the banks' rock and shore, the plazas' and terraces' back edges, the north shore and the archive terrace -
    -- off the walks, the doors and the people (tests: the prop-aware reach)
    { id = "palm_sw1", piece = "phenac.palm", x = -302, y = 3, z = 122, f = 47, scale = 1.1 },
    { id = "palm_sw2", piece = "phenac.palm", x = -314, y = 3, z = 156, f = 94, scale = 0.9 },
    { id = "palm_sw3", piece = "phenac.palm", x = -300, y = 3, z = 196, f = 141, scale = 1.2 },
    { id = "palm_sw4", piece = "phenac.palm", x = -290, y = 3, z = 248, f = 188, scale = 1.0 },
    { id = "palm_sw5", piece = "phenac.palm", x = -262, y = 3, z = 292, f = 235, scale = 1.1 },
    { id = "palm_sw6", piece = "phenac.palm", x = -232, y = 3, z = 326, f = 282, scale = 0.9 },
    { id = "palm_se7", piece = "phenac.palm", x = 302, y = 3, z = 122, f = 329, scale = 1.1 },
    { id = "palm_se8", piece = "phenac.palm", x = 314, y = 3, z = 156, f = 16, scale = 0.9 },
    { id = "palm_se9", piece = "phenac.palm", x = 300, y = 3, z = 196, f = 63, scale = 1.2 },
    { id = "palm_se10", piece = "phenac.palm", x = 290, y = 3, z = 248, f = 110, scale = 1.0 },
    { id = "palm_se11", piece = "phenac.palm", x = 262, y = 3, z = 292, f = 157, scale = 1.1 },
    { id = "palm_se12", piece = "phenac.palm", x = 232, y = 3, z = 326, f = 204, scale = 0.9 },
    { id = "palm_wp13", piece = "phenac.palm", x = -318, y = 6, z = -150, f = 251, scale = 1.0 },
    { id = "palm_wp14", piece = "phenac.palm", x = -320, y = 6, z = -24, f = 298, scale = 1.1 },
    { id = "palm_ep15", piece = "phenac.palm", x = 262, y = 6, z = -184, f = 345, scale = 1.0 },
    { id = "palm_ep16", piece = "phenac.palm", x = 300, y = 6, z = -8, f = 32, scale = 1.0 },
    { id = "palm_w117", piece = "phenac.palm", x = -412, y = 24, z = -20, f = 79, scale = 1.0 },
    { id = "palm_w118", piece = "phenac.palm", x = -398, y = 24, z = -176, f = 126, scale = 0.9 },
    { id = "palm_e119", piece = "phenac.palm", x = 412, y = 24, z = -20, f = 173, scale = 1.0 },
    { id = "palm_e120", piece = "phenac.palm", x = 398, y = 24, z = -176, f = 220, scale = 0.9 },
    { id = "palm_nw21", piece = "phenac.palm", x = -372, y = 48, z = -262, f = 267, scale = 1.0 },
    { id = "palm_nw22", piece = "phenac.palm", x = -226, y = 48, z = -354, f = 314, scale = 0.9 },
    { id = "palm_ne23", piece = "phenac.palm", x = 372, y = 48, z = -262, f = 1, scale = 1.0 },
    { id = "palm_ne24", piece = "phenac.palm", x = 232, y = 48, z = -372, f = 48, scale = 0.9 },
    { id = "palm_n125", piece = "phenac.palm", x = -176, y = 30, z = -322, f = 95, scale = 1.0 },
    { id = "palm_n126", piece = "phenac.palm", x = 176, y = 30, z = -322, f = 142, scale = 1.0 },
    { id = "palm_ns27", piece = "phenac.palm", x = -190, y = 6, z = -252, f = 189, scale = 0.9 },
    { id = "palm_ns28", piece = "phenac.palm", x = 190, y = 6, z = -252, f = 236, scale = 0.9 },
    { id = "palm_n229", piece = "phenac.palm", x = -126, y = 56, z = -384, f = 283, scale = 0.9 },
    { id = "palm_n230", piece = "phenac.palm", x = 126, y = 56, z = -384, f = 330, scale = 0.9 },
    -- mereground props: the fishers' corners on the sand, driftwood and reeds, ferns at the rock's foot, the quay's bollards
    { id = "mg_01", piece = "original2.net_rack", x = 222, y = 2, z = -34, f = 78, scale = 1, solid = false },
    { id = "mg_02", piece = "original2.rope_coil", x = 229, y = 2, z = -22, f = 0, scale = 0.9, solid = false },
    { id = "mg_03", piece = "original2.fish_crates", x = 231, y = 2, z = -36, f = 20, scale = 0.8, solid = false },
    { id = "mg_04", piece = "original2.net_rack", x = -226, y = 2, z = 34, f = 100, scale = 1, solid = false },
    { id = "mg_05", piece = "original2.rope_coil", x = -226, y = 2, z = 48, f = 0, scale = 0.9, solid = false },
    { id = "mg_06", piece = "sea_k16.driftwood", x = 208, y = 2, z = -140, f = 30, scale = 0.7, solid = false },
    { id = "mg_07", piece = "sea_k16.driftwood", x = -206, y = 2, z = -132, f = 200, scale = 0.6, solid = false },
    { id = "mg_08", piece = "sea_k16.driftwood", x = -120, y = 2, z = -204, f = 160, scale = 0.5, solid = false },
    { id = "mg_09", piece = "original.reeds", x = -184, y = 2, z = -180, f = 60, scale = 0.8, solid = false },
    { id = "mg_10", piece = "original.reeds", x = 176, y = 2, z = -186, f = 30, scale = 1, solid = false },
    { id = "mg_11", piece = "original.reeds", x = -126, y = 2, z = 328, f = 0, scale = 1, solid = false },
    { id = "mg_12", piece = "original.reeds", x = 206, y = 2, z = 196, f = 0, scale = 0.9, solid = false },
    { id = "mg_13", piece = "original.reeds", x = -222, y = 2, z = 108, f = 20, scale = 0.9, solid = false },
    { id = "mg_14", piece = "original.reeds", x = 120, y = 2, z = 318, f = 10, scale = 0.8, solid = false },
    { id = "mg_15", piece = "mt_battle.fern_cluster_a", x = -420, y = 48, z = -304, f = 67, scale = 1, solid = false },
    { id = "mg_16", piece = "mt_battle.fern_a", x = -420, y = 24, z = -104, f = 134, scale = 1, solid = false },
    { id = "mg_17", piece = "original3.dry_grass", x = -412, y = 48, z = -256, f = 201, scale = 0.8, solid = false },
    { id = "mg_18", piece = "mt_battle.fern_cluster_a", x = -332, y = 24, z = -200, f = 268, scale = 1, solid = false },
    { id = "mg_19", piece = "mt_battle.fern_a", x = -292, y = 48, z = -224, f = 335, scale = 1, solid = false },
    { id = "mg_20", piece = "original3.dry_grass", x = -292, y = 6, z = -168, f = 42, scale = 0.8, solid = false },
    { id = "mg_21", piece = "mt_battle.fern_cluster_a", x = -244, y = 48, z = -256, f = 109, scale = 1, solid = false },
    { id = "mg_22", piece = "mt_battle.fern_a", x = -244, y = 6, z = -128, f = 176, scale = 1, solid = false },
    { id = "mg_23", piece = "original3.dry_grass", x = -196, y = 6, z = -224, f = 243, scale = 0.8, solid = false },
    { id = "mg_24", piece = "mt_battle.fern_cluster_a", x = -164, y = 30, z = -344, f = 310, scale = 1, solid = false },
    { id = "mg_25", piece = "mt_battle.fern_a", x = -140, y = 56, z = -400, f = 17, scale = 1, solid = false },
    { id = "mg_26", piece = "original3.dry_grass", x = -68, y = 56, z = -432, f = 84, scale = 0.8, solid = false },
    { id = "mg_27", piece = "mt_battle.fern_cluster_a", x = 132, y = 56, z = -400, f = 151, scale = 1, solid = false },
    { id = "mg_28", piece = "mt_battle.fern_a", x = 156, y = 30, z = -344, f = 218, scale = 1, solid = false },
    { id = "mg_29", piece = "original3.dry_grass", x = 172, y = 6, z = -224, f = 285, scale = 0.8, solid = false },
    { id = "mg_30", piece = "mt_battle.fern_cluster_a", x = 204, y = 48, z = -336, f = 352, scale = 1, solid = false },
    { id = "mg_31", piece = "mt_battle.fern_a", x = 228, y = 6, z = -136, f = 59, scale = 1, solid = false },
    { id = "mg_32", piece = "original3.dry_grass", x = 260, y = 6, z = -200, f = 126, scale = 0.8, solid = false },
    { id = "mg_33", piece = "mt_battle.fern_cluster_a", x = 292, y = 6, z = -168, f = 193, scale = 1, solid = false },
    { id = "mg_34", piece = "mt_battle.fern_a", x = 300, y = 48, z = -224, f = 260, scale = 1, solid = false },
    { id = "mg_35", piece = "original3.dry_grass", x = 332, y = 24, z = -192, f = 327, scale = 0.8, solid = false },
    { id = "mg_36", piece = "mt_battle.fern_cluster_a", x = 404, y = 48, z = -248, f = 34, scale = 1, solid = false },
    { id = "mg_37", piece = "mt_battle.fern_a", x = 420, y = 24, z = -104, f = 101, scale = 1, solid = false },
    { id = "mg_38", piece = "original3.dry_grass", x = 404, y = 48, z = -336, f = 168, scale = 0.8, solid = false },
    { id = "mg_39", piece = "mt_battle.fern_cluster_b", x = -100, y = 6, z = -254, f = 40, scale = 1, solid = false },
    { id = "mg_40", piece = "mt_battle.fern_cluster_a", x = -142, y = 6, z = -254, f = 200, scale = 1, solid = false },
    { id = "mg_41", piece = "mt_battle.fern_a", x = 98, y = 6, z = -254, f = 90, scale = 1, solid = false },
    { id = "mg_42", piece = "mt_battle.fern_cluster_b", x = 142, y = 6, z = -254, f = 300, scale = 1, solid = false },
    { id = "mg_43", piece = "mt_battle.fern_a", x = -150, y = 6, z = -250, f = 10, scale = 1, solid = false },
    { id = "mg_44", piece = "mt_battle.fern_cluster_a", x = 34, y = 56, z = -432, f = 10, scale = 1, solid = false },
    { id = "mg_45", piece = "mt_battle.fern_a", x = -36, y = 56, z = -436, f = 80, scale = 1, solid = false },
    { id = "mg_46", piece = "original2.bollard", x = -140, y = 6, z = -91, f = 0, scale = 0.8, solid = false },
    { id = "mg_47", piece = "original2.bollard", x = -200, y = 6, z = -109, f = 0, scale = 0.8, solid = false },
    { id = "mg_48", piece = "original2.bollard", x = 140, y = 6, z = -109, f = 0, scale = 0.8, solid = false },
    { id = "mg_49", piece = "original2.bollard", x = 200, y = 6, z = -91, f = 0, scale = 0.8, solid = false },
    { id = "mg_50", piece = "original2.bollard", x = -32, y = 6, z = -38, f = 0, scale = 0.8, solid = false },
    { id = "mg_51", piece = "original2.bollard", x = 32, y = 6, z = -38, f = 0, scale = 0.8, solid = false },
    { id = "mg_52", piece = "original2.rope_coil", x = 40, y = 6, z = -41, f = 30, scale = 0.8, solid = false },
    { id = "mg_53", piece = "original2.rope_coil", x = -146, y = 6, z = -108, f = 0, scale = 0.8, solid = false },
    -- mereground props end
  },
  zones = { { id = "mere_shore", x = -270, y = 3, z = 210, w = 50, d = 80, h = 30, table = "dex_post.isles_land", rate = 0.03 } },
  finds = {
    { id = "mere_f1", x = -356, z = -152, item = 69, n = 1, hidden = true },   -- PP UP (the west terrace's back yard)
    { id = "mere_f2", x = 20, z = -418, item = 106, n = 2 }, -- polishA: was 60, -380 (inside the archive terrace's cliff, 56 u under its top)                  -- PEARL x2 (the archive terrace)
  },
}
