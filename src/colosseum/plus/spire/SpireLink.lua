-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ RAYQUAZA round 1: HIGHMESA SPIRE joined to the loaded content (LQ09 "Tethered Sky", COLOSSEUM_PLUS.md 31).
-- One "-- rayquaza1" line in PlusContent.load (before LegendRoad / LegendKeys, beside DeepLink):
--   * the Spire's rooms (plus:lq09_*): their organic shapes (plus/lava/LavaShape -> polish/PolishShape cave, the rock drawn
--     sculpted by plus/lava/LavaRock) before anything else reads their collision;
--   * THE VEILED STAIR's grid (spire.veil): its ROCK cells join the room's blocks; every LAMP cell gets the crew's lamp
--     post (the disc's barrel lantern, by reference; ids lq09_lamp1..n - scene subjects) and a trigger that lights it
--     (script lq09.lamp). The CLOUD cells stay open floor: a step into one is the fall (plus/spire/SpireField).
-- Idempotent (a second apply changes nothing). Original code and placement.

local Rules = require("src.colosseum.plus.spire.SpireRules")

local M = {}
M.stats = { applied = 0, rocks = 0, lamps = 0, shaped = 0 }

local function find(list, id) for i, e in ipairs(list or {}) do if e.id == id then return i, e end end return nil end
local function add(room, list, e)
  room[list] = room[list] or {}
  if not find(room[list], e.id) then room[list][#room[list] + 1] = e end
end

-- the veil's rock cells merged along each row -> rects
function M.rockRects(vl)
  local g = Rules.parseVeil(vl.rows)
  local out = {}
  for r = 1, g.h do
    local c = 1
    while c <= g.w do
      local cell = Rules.vcell(g, r, c)
      if cell and cell.kind == "rock" then
        local c1 = c
        while Rules.vcell(g, r, c1 + 1) and Rules.vcell(g, r, c1 + 1).kind == "rock" do c1 = c1 + 1 end
        out[#out + 1] = { vl.x0 + (c - 1) * vl.cell, vl.z0 + (r - 1) * vl.cell, vl.x0 + c1 * vl.cell, vl.z0 + r * vl.cell }
        c = c1 + 1
      else c = c + 1 end
    end
  end
  return out
end

function M.apply(c)
  for id, room in pairs(c and c.rooms or {}) do
    if tostring(id):find("^plus:lq09_") or tostring(id):find("^plus:e6_") or tostring(id):find("^plus:lq11_") or tostring(id):find("^plus:lq10_") or tostring(id):find("^plus:e13_") then -- rayquaza2: E6 HIGHMESA's rooms too; rayquaza3: LQ11's; rayquaza4: LQ10's
      local sp = room.spire
      local vl = sp and sp.veil
      if vl and not room._spireVeil and room.ground then
        room._spireVeil = true
        room.ground.blocks = room.ground.blocks or {}
        for _, r in ipairs(M.rockRects(vl)) do room.ground.blocks[#room.ground.blocks + 1] = r; M.stats.rocks = M.stats.rocks + 1 end
        local g = Rules.parseVeil(vl.rows)
        -- the rock cells: the desert kit's boulders by reference (no box)
        local k = 0
        for r = 1, g.h do for cc = 1, g.w do
          local cell = Rules.vcell(g, r, cc)
          if cell and cell.kind == "rock" then
            k = k + 1
            local x, z = Rules.veilCenter(vl, r, cc)
            local pieces = { "desert.boulder_c", "desert.rock_cluster", "desert.boulder_f", "desert.stone_peak_c" }
            add(room, "props", { id = "lq09_vrock" .. k, piece = pieces[(k % #pieces) + 1], x = x, y = 0, z = z, f = (k * 73) % 360, scale = 0.9, solid = false })
          end
        end end
        for i, l in ipairs(g.lamps) do
          local x, z = Rules.veilCenter(vl, l[1], l[2])
          -- the lamp post stands in the slab's north-west corner (Wes stands on the slab beside it)
          add(room, "props", { id = "lq09_lamp" .. i, piece = "lights.barrel_lantern", x = x - vl.cell * 0.32, y = 2, z = z - vl.cell * 0.32, f = 0, solid = false, scale = 0.8 })
          add(room, "triggers", { id = "lq09_lamp" .. i .. "_at", x = x, y = 0, z = z, w = vl.cell * 0.34, d = vl.cell * 0.34, script = "lq09.lamp" })
          M.stats.lamps = M.stats.lamps + 1
        end
      end
      if room.shape and not room._spireShaped then
        room._spireShaped = true
        local ok = pcall(require("src.colosseum.plus.lava.LavaShape").apply, room)
        if ok then M.stats.shaped = M.stats.shaped + 1 end
      end
    end
  end
  -- rayquaza3: the ICE VAULT's other door - the DEEP RIME's seal in the NORTHREACH (ICE r1's room, read only: a door added at
  -- load, never written to its file) opens into the COLD CAVES once the RIME KEY has turned (ice.vault_found)
  local rime = c and c.rooms and c.rooms["plus:ice_cave2"]
  if rime and c.rooms["plus:lq11_caves"] and not rime._lq11Door then
    rime._lq11Door = true
    rime.doors = rime.doors or {}
    rime.doors[#rime.doors + 1] = { id = "lq11_vault_door", x = 0, y = 0, z = -226, r = 10, to = { room = "plus:lq11_caves", entry = 3 },
      when = { flag = "ice.vault_found" } }
    M.stats.rimeDoor = 1
  end
  -- rayquaza4: the ROCK VAULT's door - DEEP DESERT r1's seal in the SUNKEN SHRINE (its room read only: a door added at load) opens
  -- onto LQ10's STONE STAIR once the seal has answered (desert.vault_found: after the credits with STRENGTH's badge)
  local ruin = c and c.rooms and c.rooms["plus:desert_ruin"]
  if ruin and c.rooms["plus:lq10_hall"] and not ruin._lq10Door then
    ruin._lq10Door = true
    ruin.doors = ruin.doors or {}
    ruin.doors[#ruin.doors + 1] = { id = "lq10_vault_door", x = 0, y = 0, z = -240, r = 10, to = { room = "plus:lq10_hall", entry = 1 },
      when = { all = { { flag = "desert.vault_found" }, { any = { { flag = "lq10k.key" }, { flag = "lq10.hall_scene" }, { flag = "lq10.seal_open" }, { flag = "lq10.done" } } } } } } -- kyogre14: + LQ10's KEY (the SEAL KEYSTONE, quests/lq10k; = lq10's legendKey HAVE)
    M.stats.ruinDoor = 1
  end
  -- rayquaza5: the SAND-CRAWLER's boarding doors - one at the foot of its stern ramp for each SIGNAL POST it can park at
  -- (plus/spire/CrawlerRules.rampAt), open while it is parked there (e13.park_<post>); into its CARGO HOLD
  for id, room in pairs(c and c.rooms or {}) do
    local cw = room.spire and room.spire.crawler
    if cw and not room._crawlerDoors then
      room._crawlerDoors = true
      local CR = require("src.colosseum.plus.spire.CrawlerRules")
      local B = CR.build(cw)
      room.doors = room.doors or {}
      for _, p in ipairs(cw.posts or {}) do
        local x, z = CR.rampAt(B, cw, p)
        add(room, "doors", { id = "board_" .. p.id, x = math.floor(x + 0.5), y = 0, z = math.floor(z + 0.5), r = 12, to = cw.board or { room = "plus:e13_hold", entry = 1 },
          when = { all = { { flag = "e13.park_" .. p.id }, { flag = "crawl16.at_r10", is = false }, { flag = "crawl16.at_r14", is = false } } } }) -- postgame16: closed while the crawler is parked on a road (quests/crawl16.lua)
        M.stats.crawlerDoors = (M.stats.crawlerDoors or 0) + 1
      end
    end
  end
  pcall(function() require("src.colosseum.plus.spire.SpireLook").installTriUV() end) -- rayquaza4: the triplanar rock picture
  M.stats.applied = M.stats.applied + 1
  return true
end

return M
