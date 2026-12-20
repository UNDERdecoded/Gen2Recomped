-- COLOSSEUM+ KYOGRE round 8 room "plus:wreck_cabin": RELL's CABIN, aft in the poachers' wreck (LQ07). A tilted captain's
-- cabin: the bunk and the chart table slid to starboard, a cage of netting where LATIOS is held (an OceanField captive: the
-- disc's battle model by reference) - RELL's last stand: Shadow LATIOS Lv 64. Pieces by reference.
local PLANK = { room = "M4_subway_B1", mat = 10, px = { 130, 386, 125, 125 }, tile = 40 } -- kyogre8 played: M3_out's strip drew as green turf; the dock planks (lq09_dock)
return {
  kind = "room",
  id = "plus:wreck_cabin",
  base = "M1_houseA_1F",
  title = "RELL'S CABIN",
  entries = { { 0, 0, 90, 180 } },
  ground = {
    kind = "cave", seatProps = true, --[[ kyogre9: the LEGENDS fix (LegendGround seats floor props on terrain relief; these flat tiers keep explicit y) ]] x0 = -150, z0 = -170, x1 = 150, z1 = 300,
    wallH = -2,
    dress = { floor = PLANK, wall = PLANK, trim = PLANK, plate = PLANK },
    clear = { 0.03, 0.03, 0.04 },
    light = { amb = { 0.44, 0.42, 0.42 }, inf = { { 0.2, 0.9, 0.3, 0.5, 0.48, 0.44 } },
      pts = { { 0, 50, 0, 1.0, 0.75, 0.45, k = { 1, 0.004, 0.0001 } }, { 0, 40, -100, 0.4, 0.6, 1.0, k = { 1, 0.004, 0.0001 } } } },
  },
  ocean = {
    -- kyogre10 (coordinator: "plank or ship textures in the wreck cabin"): the cabin drawn as the inside of the stern
    -- (ocean/OceanHull `inner`: planked floor, planked sides, frames and knees); the walk is its outline
    shape = {
      cell = 8, fill = 2,
      areas = {},
      face = { h = 1, over = 0, open = true, noLip = true, back = 4, amp = 0, scale = 30, low = 1, lowCrown = 1, tile = 36, tex = PLANK, crownTex = PLANK, tint = { 90, 70, 50 }, topDark = 0.6, seed = 97 },
      ledge = { amp = 0, tex = PLANK, tint = { 120, 90, 60 } },
    },
    hull = {
      ship = { 0, -150, 150, 118, { n = 18, bow = 0.45, teeth = 1, bite = 0 } },
      list = { -118, 0, 118, 0 }, off = 0.3, plank = 9, seam = 58,
      walk = { inset = 5, rise = 99 },
      inner = { h = 64, rib = 30 },
      crates = { { -86, -40, 14, 14, 12, 20 }, { 84, 100, 12, 12, 10, -10 } },
    },
    captives = { { id = "latios", species = 408, x = 0, y = 0, z = -96, f = 180, mh = 34, when = { flag = "lq07.done", is = false } } },
    glows = { { 0, 30, -96, 14, c = { 0.4, 0.6, 1.0 }, pulse = 1.0 } },
  },
  look = { cam = { dist = 220, pitch = 0.86 } },
  npcs = {
    { id = "lq07_rell", char = 92, x = 40, y = 0, z = -40, f = 270, talk = "lq07.talk_rell", name = "lq07.rell_name", when = { all = { { flag = "lq07.rell_ran" }, { flag = "lq07.done", is = false } } } },
  },
  props = {
    { id = "c_bunk", piece = "interiors.bed_teal", x = 80, y = 0, z = 50, f = 280 },
    { id = "c_table", piece = "interiors.desk", x = 70, y = 0, z = -50, f = 260 },
    { id = "c_chart", piece = "signage.chalkboard", x = -90, y = 0, z = 20, f = 90 },
    { id = "c_net", piece = "original2.net_rack", x = -52, y = 0, z = -110, f = 0, solid = false },
    { id = "c_net2", piece = "original2.net_rack", x = 52, y = 0, z = -110, f = 0, solid = false },
    { id = "c_lamp", piece = "lights.barrel_lantern", x = -80, y = 0, z = 80, f = 0, solid = false },
  },
  doors = {
    { id = "to_hold", x = 0, y = 0, z = 130, r = 10, to = { room = "plus:wreck_hold", entry = 2 } },
  },
}
