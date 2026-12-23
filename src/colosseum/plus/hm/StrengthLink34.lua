-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- STRENGTH r1 (COLOSSEUM_PLUS.md 34): the STRENGTH SITES joined to their rooms at content load (PlusContent.load ->
-- M.apply, after the rooms are taken), so the rooms' own files (other rounds' work) stay untouched. The sites are
-- data (hm/StrengthSites34); each one is a TEMPLATE expanded here into the room's records:
--   pocket   a rubble-walled pocket (48 x 72 inside) whose 24 u mouth holds a BOULDER: shove it in twice, walk round it
--   fissure  the same pocket with a CREVICE cell in its mouth and a boulder 48 u outside: shove it in, it fills the gap
--   ledge    a raised rock shelf (h u high) whose stair has broken away: a STEPSLOT at its face and a boulder 48 u out:
--            shove it onto the slot, it wedges and becomes the step up
--   raw      obstacles / blocks / levels / finds / props written out by hand (the puzzle room, the ore line's fissure)
-- A template's local frame: its mouth / face looks along +z, turned by `f` (a bearing, quarter turns; +z -> (sin f, cos f)).
-- Every rubble block is collision (ground.blocks) dressed with disc rock pieces (by reference, solid = false).

local M = {}
M.stats = { applied = 0, sites = 0, missing = 0 }
M.ROCKS = { "desert.boulder_b", "desert.boulder_c", "desert.boulder_e", "desert.boulder_b" }

local floor = math.floor

local function rot(f, x, z)
  local q = floor(((f or 0) % 360 + 45) / 90) % 4
  if q == 0 then return x, z elseif q == 1 then return z, -x elseif q == 2 then return -x, -z end
  return -z, x
end
-- a local box -> a world box (the template's origin ox, oz)
local function rbox(f, ox, oz, b)
  local ax, az = rot(f, b[1], b[2])
  local bx, bz = rot(f, b[3], b[4])
  local out = { ox + math.min(ax, bx), oz + math.min(az, bz), ox + math.max(ax, bx), oz + math.max(az, bz) }
  if b[5] then out[5] = b[5] end
  return out
end
local function rpt(f, ox, oz, x, z) local a, b = rot(f, x, z); return ox + a, oz + b end
M.rot, M.rbox, M.rpt = rot, rbox, rpt

-- the records a site adds: { blocks, levels, obstacles, finds, props }
function M.expand(site)
  local out = { blocks = {}, levels = {}, obstacles = {}, finds = {}, props = {} }
  local f, ox, oz, id = site.f or 0, site.x, site.z, site.id
  local function block(b) out.blocks[#out.blocks + 1] = rbox(f, ox, oz, b) end
  local function find(x, z)
    if not site.item then return end
    local wx, wz = rpt(f, ox, oz, x, z)
    out.finds[#out.finds + 1] = { id = id .. "_find", x = wx, z = wz, item = site.item, n = site.n or 1, y = site.findY }
  end
  if site.kind == "pocket" or site.kind == "fissure" then
    -- inside: x -24..24, z -72..0; the mouth x -24..0 at z 0..12; rubble 12 u thick round it
    block({ -36, -84, -24, 12 }); block({ 24, -84, 36, 12 }); block({ 0, 0, 24, 12 })
    if site.back ~= false then block({ -24, -84, 24, -72 }) end
    if site.kind == "pocket" then
      local bx, bz = rpt(f, ox, oz, -12, 6)
      out.obstacles[#out.obstacles + 1] = { id = id .. "_boulder", kind = "boulder", x = bx, y = 0, z = bz, look = site.look or "str34.boulder_look" }
    else
      local cx, cz = rpt(f, ox, oz, -12, 6)
      out.obstacles[#out.obstacles + 1] = { id = id .. "_crevice", kind = "crevice", x = cx, y = 0, z = cz, w = 24, d = 24, look = site.crackLook or "str34.crevice_look" }
      local bx, bz = rpt(f, ox, oz, -12, 54)
      out.obstacles[#out.obstacles + 1] = { id = id .. "_boulder", kind = "boulder", x = bx, y = 0, z = bz, look = site.look or "str34.boulder_look" }
    end
    -- STRENGTH r4: `findAt` = the find's spot in the template's frame when a room's reshaped outline (POLISH A StructA)
    -- has eaten the pocket's back - the find must sit on the floor the outline keeps
    find(site.findAt and site.findAt[1] or 12, site.findAt and site.findAt[2] or -54)
  elseif site.kind == "chasm" then
    -- strength2: a CHASM two cells deep before a walled side area (inside x -36..36, z -96..-24): the chasm's corridor
    -- x -12..12, z -24..24 between rubble; boulder 1 straight out (0, 60), boulder 2 to the side (24, 60) - boulder 1 fills
    -- the near cell, boulder 2 is shoved across into line, then over the filled cell into the far one
    block({ -48, -108, 48, -96 }); block({ -48, -96, -36, -12 }); block({ 36, -96, 48, -12 })
    block({ -36, -24, -12, -12 }); block({ 12, -24, 36, -12 })
    block({ -24, -12, -12, 24 }); block({ 12, -12, 24, 24 })
    local q = floor(((f or 0) % 360 + 45) / 90) % 2
    local cx, cz = rpt(f, ox, oz, 0, 0)
    out.obstacles[#out.obstacles + 1] = { id = id .. "_chasm", kind = "crevice", x = cx, y = 0, z = cz, w = q == 1 and 48 or 24, d = q == 1 and 24 or 48,
      cross = q == 1 and "x" or "z", look = site.crackLook or "str34.chasm_look" }
    local b1x, b1z = rpt(f, ox, oz, 0, 60)
    local b2x, b2z = rpt(f, ox, oz, 24, 60)
    out.obstacles[#out.obstacles + 1] = { id = id .. "_b1", kind = "boulder", x = b1x, y = 0, z = b1z, look = site.look or "str34.boulder_look" }
    out.obstacles[#out.obstacles + 1] = { id = id .. "_b2", kind = "boulder", x = b2x, y = 0, z = b2z, look = site.look or "str34.boulder_look" }
    find(18, -66)
  elseif site.kind == "ledge" then
    local h = site.h or 16
    -- the shelf: x -24..24, z -48..0 (h high); the slot's cell in front of its face (0, 12); the boulder 48 u out
    local lv = rbox(f, ox, oz, { -24, -48, 24, 0, h })
    out.levels[#out.levels + 1] = lv
    local sx, sz = rpt(f, ox, oz, 0, 12)
    out.obstacles[#out.obstacles + 1] = { id = id .. "_slot", kind = "stepslot", x = sx, y = 0, z = sz, h = h, f = ((f or 0) + 180) % 360, look = site.slotLook or "str34.step_look" }
    local bx, bz = rpt(f, ox, oz, 0, 60)
    out.obstacles[#out.obstacles + 1] = { id = id .. "_boulder", kind = "boulder", x = bx, y = 0, z = bz, look = site.look or "str34.boulder_look" }
    find(0, -24)
    site.findY = h
    if out.finds[1] then out.finds[1].y = h end
  end
  -- hand-written records
  for _, k in ipairs({ "blocks", "levels", "obstacles", "finds", "props" }) do
    for _, e in ipairs(site[k] or {}) do out[k][#out[k] + 1] = e end
  end
  -- rubble dressing: disc rocks along every block (no collision of their own - the block is the collision)
  if site.dress ~= false then
    local n = 0
    for _, b in ipairs(out.blocks) do
      local w, d = b[3] - b[1], b[4] - b[2]
      local len, along = math.max(w, d), w >= d
      local k = math.max(1, floor(len / 14 + 0.5))
      for i = 0, k - 1 do
        n = n + 1
        local t = (i + 0.5) / k
        local x = along and (b[1] + w * t) or (b[1] + b[3]) / 2
        local z = along and (b[2] + b[4]) / 2 or (b[2] + d * t)
        out.props[#out.props + 1] = { id = ("%s_rock%d"):format(id, n), piece = site.rock or M.ROCKS[(n % #M.ROCKS) + 1], x = x, y = 0, z = z,
          f = (n * 67) % 360, scale = (site.rockScale or 0.62) + (n % 3) * 0.08, solid = false }
      end
    end
  end
  return out
end

-- where Wes walks up to a site from (the open floor in front of it) and the window its puzzle lives in (the checker)
function M.approach(site)
  if site.start then return site.start[1], site.start[2] end
  local f, ox, oz = site.f or 0, site.x, site.z
  if site.kind == "pocket" then return rpt(f, ox, oz, -12, 40) end
  if site.kind == "fissure" then return rpt(f, ox, oz, -12, 84) end
  if site.kind == "chasm" then return rpt(f, ox, oz, 0, 100) end
  if site.kind == "ledge" then return rpt(f, ox, oz, 0, 92) end
  return ox, oz
end
function M.window(site, pad)
  pad = pad or 130
  if site.window then return site.window end
  local cx, cz = site.x, site.z
  if site.kind ~= "raw" then local ax, az = M.approach(site); cx, cz = (site.x + ax) / 2, (site.z + az) / 2 end
  return { cx - pad, cz - pad, cx + pad, cz + pad }
end

-- the + flag a site's obstacle sets when it is done (Strength34.keyOf's rule; kept here so the link stays pure)
function M.doneKey(roomName, id)
  return ("str34.%s.%s_done"):format(tostring(roomName or "?"):gsub("^plus:", ""):gsub("[^%w_]", "_"), tostring(id):gsub("[^%w_%.]", "_"))
end

-- join every site to its room (c = the loaded content); errors into c.errors
function M.apply(c)
  local okS, sites = pcall(require, "src.colosseum.plus.hm.StrengthSites34")
  if not okS then c.errors[#c.errors + 1] = "strength sites: " .. tostring(sites); return end
  for _, site in ipairs(sites.list or {}) do
    local room = c.rooms[site.room]
    if not room then M.stats.missing = M.stats.missing + 1; c.warnings[#c.warnings + 1] = ("strength34 site %s: room %s is not loaded"):format(site.id, tostring(site.room))
    elseif type(room.ground) ~= "table" then c.errors[#c.errors + 1] = ("strength34 site %s: room %s has no assembled ground"):format(site.id, site.room)
    else
      local add = M.expand(site)
      local g = room.ground
      -- strength2: a break in one of the room's walls (a shortcut a boulder fills): the wall box is cut in two round the gap
      for _, sp in ipairs(site.splits or {}) do
        local w0 = sp.wall
        local hit
        for i, w in ipairs(g.walls or {}) do
          if math.abs(w[1] - w0[1]) < 0.5 and math.abs(w[2] - w0[2]) < 0.5 and math.abs(w[3] - w0[3]) < 0.5 and math.abs(w[4] - w0[4]) < 0.5 then hit = i end
        end
        if not hit then c.errors[#c.errors + 1] = ("strength34 site %s: wall %s not in %s"):format(site.id, table.concat(w0, ","), site.room)
        else
          local w = g.walls[hit]
          local alongX = (w[3] - w[1]) >= (w[4] - w[2])
          local a2, b2 = { w[1], w[2], w[3], w[4], w[5] }, { w[1], w[2], w[3], w[4], w[5] }
          if alongX then a2[3], b2[1] = sp.gap[1], sp.gap[2] else a2[4], b2[2] = sp.gap[1], sp.gap[2] end
          a2.str34split, b2.str34split = site.id, site.id
          table.remove(g.walls, hit)
          table.insert(g.walls, hit, b2)
          table.insert(g.walls, hit, a2)
          M.stats.splits = (M.stats.splits or 0) + 1
        end
      end
      g.blocks = g.blocks or {}
      g.levels = g.levels or {}
      for _, b in ipairs(add.blocks) do b.str34 = site.id; g.blocks[#g.blocks + 1] = b end
      for _, l in ipairs(add.levels) do l.str34 = site.id; g.levels[#g.levels + 1] = l end
      for _, k in ipairs({ "obstacles", "finds", "props" }) do
        room[k] = room[k] or {}
        for _, e in ipairs(add[k]) do e.str34 = site.id; room[k][#room[k] + 1] = e end
      end
      -- strength2: no `hint` here (that field is the rooms' TEXT KEY); the PLUS UX registry knows the kinds
      -- (Strength34 registers crevice / stepslot in plus/ux/ObjectHints.KIND; a done one is spent: alive = false)
      room.str34 = room.str34 or {}
      room.str34[#room.str34 + 1] = site
      M.stats.sites = M.stats.sites + 1
    end
  end
  M.stats.applied = M.stats.applied + 1
end

return M
