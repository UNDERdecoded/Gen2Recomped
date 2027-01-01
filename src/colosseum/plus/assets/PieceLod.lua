-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- FAR VERSIONS of placed library pieces (CPLUS-MODELS-2, 2026-12-29, tag "-- cpmodel2").
--
-- A library model "lib_x" with a "lib_x_lod" beside it (data/models/library_cpmodel2.lua) is drawn with that one while it
-- stands far from what the camera looks at: the same shape on about a third of the triangles, with the SAME pictures (equal
-- bytes = one image in the TexCache), so it costs no texture memory. PiecesField.place attaches it, PiecesField.frame swaps
-- it. Collision, shape, prompts and lights keep coming from the full model's piece. CPMODEL2OFF=1 / M.ON = false = never.

local M = {}
M.ON = os.getenv("CPMODEL2LOD") ~= "0"
M.NEAR, M.PER_RADIUS, M.HYST = 260, 2.0, 24 -- far = NEAR + PER_RADIUS x the piece's half diagonal; HYST = no flicker at the line
M.NEAR_LOW, M.PER_RADIUS_LOW = 130, 1.0   -- ms3: the LOW preset (phones) changes over nearer; the other presets are as before
M.EVERY = 6                                -- frames between two looks at the distances
M.stats = { attached = 0, swaps = 0, far = 0 }

-- the distance at which a piece changes over
function M.distance(info, scale, low)
  local a, b = info and info.bmin, info and info.bmax
  local near, per = low and M.NEAR_LOW or M.NEAR, low and M.PER_RADIUS_LOW or M.PER_RADIUS
  if not (a and b) then return near end
  local w, h, d = b[1] - a[1], b[2] - a[2], b[3] - a[3]
  return near + per * 0.5 * math.sqrt(w * w + h * h + d * d) * (scale or 1)
end

-- after the actor `a` was made for the prop `e` (PiecesField.place); content = the PlusContent result its model came from
function M.attach(f, a, e, content)
  a.pieceLod = nil
  local MI = package.loaded["src.colosseum.plus.PlusModelImport"]
  local m = a.m
  local def = m and m.piece and m.piece.def
  if not (M.ON and MI and MI.CPMODEL2 and m.mesh and def and m.piece.original and type(def.model) == "string") then return false end
  local id = def.model:gsub("^plus:", "") .. "_lod"
  if not (content and content.models and content.models[id]) then return false end
  if MI.CPMODEL3 == false and tostring(content.models[id].file):find("_lod_cpm3", 1, true) then return false end -- cpmodel3: its far versions go with its switch
  if MI.CPMODEL4 == false and tostring(content.models[id].file):find("_lod_cpm4", 1, true) then return false end -- cpmodel4: the same for the fourth batch
  if MI.CPMODEL5 == false and tostring(content.models[id].file):find("_lod_cpm5", 1, true) then return false end -- cpmodel5: the same for the fifth batch
  if MI.CPMODEL6 == false and tostring(content.models[id].file):find("_lod_cpm6", 1, true) then return false end -- cpmodel6: the same for the sixth batch
  if MI.CPMODEL7 == false and tostring(content.models[id].file):find("_lod_cpm7", 1, true) then return false end -- cpmodel7: the same for the seventh batch
  if MI.CPCMOD2 == false and MI.CPCMOD2_OLD(content.models[id].file) ~= content.models[id].file then return false end -- cpcmod2: the same for its pieces
  local far = MI.fieldModel(f, id, content)
  if not (far and far.mesh) then return false end
  if far.piece ~= m.piece then
    if def.lit ~= true then far.rec.lights = nil end -- as Pieces.fieldModel does for the full one
    far.piece, far.tc = m.piece, m.tc                -- PiecesField.light / .tick treat both alike
  end
  local d = M.distance(m.piece.info, tonumber(e and e.scale) or 1)
  local l = M.distance(m.piece.info, tonumber(e and e.scale) or 1, true) -- ms3
  a.pieceLod = { near = m, far = far, on = d * d, off = (d - M.HYST) ^ 2, onLow = l * l, offLow = (l - M.HYST) ^ 2 }
  M.stats.attached = M.stats.attached + 1
  M.list = nil
  return true
end

-- once per frame: no tables made, and only every few frames any work at all
function M.frame(f)
  local tick = (M.tick or 0) + 1
  M.tick = tick
  if not (f and f.npcs) then return end
  if M.list == nil or M.npcs ~= f.npcs or M.count ~= #f.npcs then
    local l = {}
    for _, a in ipairs(f.npcs) do if a.pieceLod then l[#l + 1] = a end end
    M.list, M.npcs, M.count = l, f.npcs, #f.npcs
  elseif tick % M.EVERY ~= 0 then return end
  local c, p = f.camTarget, f.player
  local cx, cz = c and c[1] or p and p.x, c and c[3] or p and p.z
  if not cx then return end
  local far = 0
  local G = package.loaded["src.colosseum.render.gfx.Gfx"] -- ms3: asked with the distances, not every frame
  local okE, eff = pcall(G and G.eff or type, 0)
  local low = okE and type(eff) == "table" and eff.preset == "low" or false
  M.low = low
  for i = 1, #M.list do
    local a = M.list[i]
    local L = a.pieceLod
    local dx, dz = (a.x or 0) - cx, (a.z or 0) - cz
    local d2 = dx * dx + dz * dz
    local on, off = low and L.onLow or L.on, low and L.offLow or L.off
    local isFar = a.m == L.far
    if isFar and (d2 < off or not M.ON) then a.m = L.near; isFar = false; M.stats.swaps = M.stats.swaps + 1
    elseif not isFar and a.m == L.near and d2 > on and M.ON then a.m = L.far; isFar = true; M.stats.swaps = M.stats.swaps + 1 end
    if isFar then far = far + 1 end
  end
  M.stats.far = far
end

return M
