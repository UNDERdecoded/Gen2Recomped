-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POLISH B (2026-12-21; user: "make sure ... the doorways are proper doorways"): FRAMED DOORWAYS ON ANY WALL.
-- polish/PolishExit frames cave mouths on north faces only; a + room's doors also sit in west / east walls, at the
-- back of mine galleries, on raised floors. A ground's `polish.doorways` list adds, at build time, to the dressed mesh
-- (hm/HmGround.dressParts, one "-- polishB" line; visual only - the doors' triggers and the collision are the room's own):
--
--   ground.polish.doorways = { {
--     x, z, y?,            -- the doorway's foot at the wall face (the door's trigger stands just in front of it)
--     f = deg?,            -- the way the opening FACES (0 = toward +z, the camera: a door in a north wall; 90 = toward +x:
--                          -- a door in a west wall; 270 = an east wall; 180 = a south wall)
--     kind = "mine" | "rock" | "door" | "stair",
--                          -- mine: timber posts + lintel, a second set deeper in, a dark tunnel (a mine gallery's way on)
--                          -- rock: rough rock jambs and lintel, shoulders, a dark tunnel (a cave passage)
--                          -- door: a moulded frame, threshold step and a dark recess for the game's door panel (`look`)
--                          -- stair: a framed opening with steps going up into the dark
--     w?, h?, depth?,      -- the opening (default 26 x 30) and how far the tunnel / recess runs into the wall
--     s?, s2?, tint?,      -- surfaces (names from the ground's dress / terrain / polish / hall surfaces): s the frame
--                          -- (rock / trim), s2 the timber or the steps; tint for both
--   } }
-- Every picture is a disc atlas sub-rectangle BY REFERENCE (hm/HmDress.resolve) through the room's own surfaces.

local M = {}
M.stats = { builds = 0, doorways = 0, tris = 0 }
local min, max, rad, cos, sin = math.min, math.max, math.rad, math.cos, math.sin

-- pure: the local frame of a doorway: P(u, y, v) -> world x, y, z (u across, v out of the wall toward the room)
function M.frame(rec)
  local f = rad(rec.f or 0)
  local ax, az = cos(f), -sin(f)     -- across
  local ox, oz = sin(f), cos(f)      -- out of the wall
  local x0, z0, y0 = rec.x or rec[1], rec.z or rec[2], rec.y or 0
  return function(u, y, v) return x0 + ax * u + ox * v, y0 + y, z0 + az * u + oz * v end, { ax, 0, az }, { ox, 0, oz }
end

function M.extend(f, def, parts)
  local P = def and def.polish
  local list = P and P.doorways
  if type(list) ~= "table" or #list == 0 or type(parts) ~= "table" then return parts end
  local D = require("src.colosseum.plus.hm.HmDress")
  local Models = require("src.colosseum.plus.hm.HmModels")
  local PH = require("src.colosseum.plus.polish.PolishHall")
  local recs = {}
  for k, v in pairs(def.dress or {}) do recs[k] = v end
  for k, v in pairs((def.terrain and def.terrain.surfaces) or {}) do recs[k] = v end
  for k, v in pairs((P and P.surfaces) or {}) do recs[k] = v end
  for k, v in pairs((P and P.hall and P.hall.surfaces) or {}) do recs[k] = v end
  local S, BUF, ORDER = {}, {}, {}
  local function buf(name)
    if BUF[name] then return BUF[name], S[name] end
    if S[name] == nil then S[name] = (recs[name] and D.resolve(f, recs[name])) or false end
    if not S[name] then return nil end
    BUF[name] = Models.buf()
    ORDER[#ORDER + 1] = name
    return BUF[name], S[name]
  end
  local function pick(name, ...)
    local B, Sf = buf(name or "wall")
    if B then return B, Sf end
    for _, n in ipairs({ ... }) do B, Sf = buf(n); if B then return B, Sf end end
    return nil
  end
  local tris = 0
  local function shade(c, k) return { min(255, c[1] * k), min(255, c[2] * k), min(255, c[3] * k), 255 } end
  for _, rec in ipairs(list) do
    local Pt, A, O = M.frame(rec)
    local UP = { 0, 1, 0 }
    local nA, nO = { -A[1], 0, -A[3] }, { -O[1], 0, -O[3] }
    local kind = rec.kind or "rock"
    local w, h, dp = rec.w or 26, rec.h or 30, rec.depth or 16
    local tint = rec.tint or { 226, 220, 212 }
    local sFrame = rec.s or (kind == "mine" and "wood" or (kind == "door" and "trim" or "rock"))
    local sTwo = rec.s2 or (kind == "mine" and "wood" or sFrame)
    -- a box in the doorway's own axes (u across, y up, v out of the wall)
    local function obox(s, u0, y0, v0, u1, y1, v1, t)
      local B, Sf = pick(s, "trim", "wall")
      if not B then return end
      local c = t or tint
      local x, y, z
      x, y, z = Pt(u0, y0, v1); tris = tris + PH.face(B, Sf, { x, y, z }, A, UP, u1 - u0, y1 - y0, O, shade(c, 1.0))      -- front
      -- (no back face: it lies on the wall and would tie with its neighbours' - polishB zfight)
      x, y, z = Pt(u0, y0, v0); tris = tris + PH.face(B, Sf, { x, y, z }, O, UP, v1 - v0, y1 - y0, nA, shade(c, 0.82))   -- left
      x, y, z = Pt(u1, y0, v1); tris = tris + PH.face(B, Sf, { x, y, z }, nO, UP, v1 - v0, y1 - y0, A, shade(c, 0.9))    -- right
      x, y, z = Pt(u0, y1, v1); tris = tris + PH.face(B, Sf, { x, y, z }, A, nO, u1 - u0, v1 - v0, UP, c)                -- top
    end
    -- the dark tunnel / recess: it stands OUT of the wall face (v 0 .. dp, as polish/PolishExit's mouths - the room's
    -- wall is solid): side walls, ceiling and floor darkening from the frame's face (v = dp) to a black back on the wall
    local function tunnel(s, steps)
      local B, Sf = pick(s, "wall", "floor")
      if not B then return end
      local w, h = w - 0.6, h - 0.3 -- (polishB zfight: inset 0.3 inside the jambs / under the head - no coplanar ties)
      local function fade(t, k) local q = 1 - t; return { 70 * q * k, 60 * q * k, 52 * q * k, 255 } end
      local x, y, z
      x, y, z = Pt(-w / 2, 0, dp); tris = tris + PH.face(B, Sf, { x, y, z }, nO, UP, dp, h, A, function(a) return fade(a / dp, 1) end)
      x, y, z = Pt(w / 2, 0, 0); tris = tris + PH.face(B, Sf, { x, y, z }, O, UP, dp, h, nA, function(a) return fade(1 - a / dp, 1) end)
      x, y, z = Pt(-w / 2, h, dp); tris = tris + PH.face(B, Sf, { x, y, z }, A, nO, w, dp, { 0, -1, 0 }, function(_, b) return fade(b / dp, 0.8) end)
      if not steps then
        x, y, z = Pt(-w / 2, 0.15, dp); tris = tris + PH.face(B, Sf, { x, y, z }, A, nO, w, dp, UP, function(_, b) return fade(b / dp, 1.25) end)
      else
        -- steps UP into the dark: n treads, each higher and darker (the room's floor hides anything below it)
        local n = 4
        local B2, S2 = pick(sTwo, "floor", "wall")
        local rise = math.min(2.2, h * 0.3 / n)
        for i = 0, n - 1 do
          local v0, v1 = dp - dp * i / n, dp - dp * (i + 1) / n
          local yy = 0.15 + (i + 1) * rise
          local q = 1 - (i + 0.5) / n
          x, y, z = Pt(-w / 2, yy, v0); tris = tris + PH.face(B2 or B, S2 or Sf, { x, y, z }, A, nO, w, v0 - v1, UP, { 160 * q, 146 * q, 130 * q, 255 })
          x, y, z = Pt(-w / 2, yy - rise, v0); tris = tris + PH.face(B2 or B, S2 or Sf, { x, y, z }, A, UP, w, rise, O, { 80 * q, 70 * q, 60 * q, 255 })
        end
      end
      x, y, z = Pt(-w / 2, 0, 0.3); tris = tris + PH.face(B, Sf, { x, y, z }, A, UP, w, h, O, { 0, 0, 0, 255 })
    end
    local F = dp
    if kind == "rock" then
      local fw = rec.frame or 7
      obox(sFrame, -w / 2 - fw, 0, 0, -w / 2, h + 2, F + 1)
      obox(sFrame, w / 2, 0, 0, w / 2 + fw, h + 4, F + 2)
      obox(sFrame, -w / 2 - fw - 2, h, 0, w / 2 + fw + 3, h + 9, F + 2.5)
      obox(sFrame, -w / 2 - fw - 5, 0, 0, -w / 2 - fw - 0.3, h * 0.55, F - 2)
      obox(sFrame, w / 2 + fw + 0.3, 0, 0, w / 2 + fw + 6, h * 0.7, F - 1)
      tunnel(sFrame)
    elseif kind == "mine" then
      -- timber sets: two posts + a cap beam at the mouth, another set further in, the rock around them (cheeks + a brow)
      local pw = 4.5
      obox(sFrame, -w / 2 - pw - 8, 0, 0, -w / 2 - pw - 0.3, h + 6, F - 1)
      obox(sFrame, w / 2 + pw + 0.3, 0, 0, w / 2 + pw + 8, h + 8, F - 1)
      obox(sFrame, -w / 2 - pw - 8.4, h + 5, 0, w / 2 + pw + 8.4, h + 12, F - 0.6)
      obox(sTwo, -w / 2 - pw, 0, F - pw, -w / 2, h + 0.6, F)
      obox(sTwo, w / 2, 0, F - pw, w / 2 + pw, h + 0.6, F)
      obox(sTwo, -w / 2 - pw - 3, h, F - pw - 1, w / 2 + pw + 3, h + 5, F + 0.5)
      obox(sTwo, -w / 2 + 0.5, h - 1.5, F * 0.4, w / 2 - 0.5, h - 0.5, F * 0.4 + 3, shade(tint, 0.55))
      obox(sTwo, -w / 2 + 0.5, 0, F * 0.4 + 0.2, -w / 2 + 3, h - 1.6, F * 0.4 + 2.8, shade(tint, 0.55))
      obox(sTwo, w / 2 - 3, 0, F * 0.4 + 0.2, w / 2 - 0.5, h - 1.6, F * 0.4 + 2.8, shade(tint, 0.55))
      tunnel(sFrame)
    elseif kind == "door" then
      -- a moulded frame (jambs, a head with a cornice) standing proud of the wall, a threshold step, a dark recess behind
      local jw = rec.jamb or 4
      obox(sFrame, -w / 2 - jw, 0, 0, -w / 2, h + jw + 0.6, F + 2)
      obox(sFrame, w / 2, 0, 0, w / 2 + jw, h + jw + 0.6, F + 2)
      obox(sFrame, -w / 2 - jw - 1.5, h + jw, 0, w / 2 + jw + 1.5, h + jw + 3, F + 3)
      obox(sTwo, -w / 2 - jw - 0.4, 0, 0, w / 2 + jw + 0.4, 1.2, F + 5)
      tunnel(rec.sDark or sFrame)
    elseif kind == "stair" then
      local jw = rec.jamb or 5
      obox(sFrame, -w / 2 - jw, 0, 0, -w / 2, h + 2, F + 2)
      obox(sFrame, w / 2, 0, 0, w / 2 + jw, h + 2, F + 2)
      obox(sFrame, -w / 2 - jw - 1, h, 0, w / 2 + jw + 1, h + 6, F + 3)
      tunnel(sFrame, true)
    end
    M.stats.doorways = M.stats.doorways + 1
  end
  for _, name in ipairs(ORDER) do
    local B = BUF[name]
    if B.n > 0 then parts[#parts + 1] = { verts = B.v, tex = S[name].tex, surface = "polishB_doorway_" .. name } end
  end
  M.stats.builds = M.stats.builds + 1
  M.stats.tris = tris
  return parts
end

return M
