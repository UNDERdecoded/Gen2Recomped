-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-FIELDSHADOW-1 (-- xdshadow1): THE FIELD CHARACTERS' CAST SHADOWS (the game's GSmodel shadow in the field).
-- Installed by Xd6Field.install (one tagged line). XD field only (getmetatable(f.scripts) == XdFieldScripts).
-- XDFSHADOW1=0 = before (the port's blob discs / shadow-map casters).
--
-- FROM CODE (start.dol USA, RAM of Dolphin story states 280 M3_shrine_1F, 400 M2_out, 990 D7_out; kit xd/fshadow1 NOTES):
--   * WHO CASTS: every field character. When a character's model is made (0x8029EB98 / 0x8029EDE8) the game flags it
--     (0x800FE390 bit 1, + bit 4 for the player) and gives it a shadow light (0x800FE214 -> model +0x5F0; an AMBIENT
--     light is refused). Treasure boxes and room props are not characters and get none.
--   * WHICH LIGHT: the room's own shadow light when the room names one (0x80122D3C -> 0x80105AEC, the light registry of
--     the room's sets: D7_out's = its BLACK point light (-26.151, 585.431, 5.985), set 5 - the shadow camera's eye in
--     RAM to the third decimal); else one of two FOLLOW lights ([r13-0x4238] / [r13-0x4234]): light 0 for the player,
--     light 1 for everyone else. 0x802A01D4 moves them every frame: point lights at (x, 2500, z) aimed at (x, 0, z) over
--     the first shown character of their group (2500.0 = r2-0x4518) - so in most rooms the shadow falls straight down
--     (RAM 280 / 400: (44, 2500, 16) over the player at (44.1, 9.0, 16.0)).
--   * GROUPS (0x800FDB74 -> 0x800FE648 / 0x800FEBB0): 5 slots at 0x80443358 (0x58 each); a model joins a slot with the
--     same receiver (the room) and light whose first model is within 70 units (distance squared < 4900 = r13-0x4ED4),
--     up to 16 models; no free slot = no shadow (flag 0x800). Not drawn: models 350 units or more from the camera eye
--     (0x800F75F0 vs r13-0x7AEC), models scaled under 0.01.
--   * DRAWN (0x800FD4D4, sysdolphin HSD_Shadow): per slot the light camera (frustum / point light, near 0.1, far 3000)
--     looks from the light at the mean of the slot's models, the frustum fitted to their boxes + 4.0 (r13-0x4ED0); the
--     models are rendered into one 384 x 384 texture (r13-0x4EDC / -0x4ED8, set by 0x800FE54C) and that texture is
--     projected onto the receiver (the room), darkening by colour 0x80 (r13-0x4EE0: the floor keeps ~0.50).
-- PORT: per group a 384 x 384 colour canvas (dpiscale 1; 256 on a phone) gets its members drawn from the light (the
--   shadow pass's plain draw: no second skinning); after the scene, a floor decal per member (Xd77BattlerShadow's
--   projector shader: depth test, no depth write) reads the group's canvas through the same light matrix. Members of a
--   group split the floor between them (each decal keeps the pixels nearest its own shadow centre), so where two
--   shadows meet the floor is darkened once, as the game's single projection does.
--   The graphics preset is honoured: SHADOWS = OFF (the LOW preset, phones' default) draws none; BLOB / MAP draw these
--   instead of the port's blob discs / shadow-map casters for those characters (noBlob16 / noCast77), never both.
-- RECONSTRUCTED: the receiver as a plane at each character's feet (the game projects onto the room mesh: the same on
--   flat floors); "the room names a shadow light" read as "the room's light record has a black point light" (the id the
--   room gives is not in the cache; true for D7_out); the follow light's group = the port's player / its first shown
--   NPC (the game's test 0x8014DBA8 not traced further). No game data here.
local M = { ON = os.getenv == nil or os.getenv("XDFSHADOW1") ~= "0" }
M.stats = { casters = 0, groups = 0, draws = 0, frames = 0, ms = 0, light = "-" }
M.RES = 384 -- FROM CODE: the field's shadow texture size
M.PHONE_RES = 256
M.PHONE_EVERY = 2 -- a phone re-renders the silhouettes every 2nd frame
M.LIGHT_REFRESH = 0.5 -- seconds between looks at the room's light record
M.MARGIN = 4.0 -- FROM CODE: the frustum bound over the boxes
M.GROUP_D2 = 4900 -- FROM CODE: a slot takes models within 70 units of its first
M.FAR = 350 -- FROM CODE: no shadow at 350 units or more from the camera eye
M.FOLLOW_Y = 2500 -- FROM CODE: the follow lights' height
M.SLOTS, M.PER_SLOT = 5, 16 -- FROM CODE
M.LIFT = 0.3 -- the decal over the feet: a room's drawn floor can sit a few tenths over its collision floor (M3_shrine_1F's platform hid a 0.04 decal; 0.3 shows it, kit runs y03 / y08)

local function S76() return require("src.xd.Xd76BallShadow") end

-- xdopen29: THE RECEIVER IS THE ROOM, NOT THE AIR. The port lays each decal on a plane at the caster's feet (RECONSTRUCTED above:
-- the game projects onto the room mesh). The opening's SHADOW LUGIA (scene 15: actor at y 746, 0-90 units from the eye, kit
-- probe SHAD29 run o29e) got a hard silhouette on a plane in mid-air under it, where Dolphin (N1455..N1550) shows none - the
-- game's projection falls on the room far below, out of the shot. AIR29: a caster with no walkable room floor within
-- AIR_GAP under its feet (FieldCollision:floorAt; a room with no collision = no floor) draws no decal; it stays opted out of
-- the port's blob / shadow map (the game has only this shadow). Walking characters (floor at their feet) unchanged.
-- XD29AIR=0 = before.
M.AIR29 = os.getenv == nil or os.getenv("XD29AIR") ~= "0"
M.AIR_GAP = 40
function M.onFloor29(f, a)
  local coll = f and f.coll
  if not (coll and coll.floorAt and a and a.x and a.z) then return false end
  local ok, fy = pcall(coll.floorAt, coll, a.x, a.z, a.y or 0, 2)
  return ok and fy ~= nil and (a.y or 0) - fy <= M.AIR_GAP
end

-- (pure) the room's shadow light in a GfxLightsImport record: its first black point light (x, y, z) or nil
function M.roomLight(rec)
  if type(rec) ~= "table" or type(rec.pts) ~= "table" then return nil end
  for _, p in ipairs(rec.pts) do
    if type(p) == "table" and p[1] and p[2] and p[3] and (p[4] or 0) + (p[5] or 0) + (p[6] or 0) <= 0.004 then return p[1], p[2], p[3] end
  end
  return nil
end

-- (pure) the bound of a field character: centre (box centre, port world), radius (largest half extent), feet y
function M.boundOf(a)
  local rec = a and a.m and a.m.rec
  local mx, mn = rec and rec.bmax, rec and rec.bmin
  if not (mx and mn and a.x and a.z) then return nil end
  local s = tonumber(a.scale) or 1
  if s < 0.01 then return nil end -- FROM CODE: models scaled under 0.01 cast none
  local h = 0
  for i = 1, 3 do h = math.max(h, ((mx[i] or 0) - (mn[i] or 0)) / 2) end
  if h <= 0 then return nil end
  return a.x, (a.y or 0) + ((mx[2] or 0) + (mn[2] or 0)) / 2 * s, a.z, h * s
end

-- (pure) the casters of an XD field: the player (unless hidden) first, then the shown NPCs that are characters (the
-- treasure boxes are not), each within FAR of the eye (when known)
function M.castersOf(f, eye)
  local boxes = {}
  for _, b in ipairs(f.box21 or {}) do if b.a then boxes[b.a] = true end end
  local out = {}
  local function add(a, player)
    if type(a) ~= "table" or a.hidden or a.ghost21 or boxes[a] or not a.draw or not M.boundOf(a) then return end
    if (a.fade or 1) <= 0.02 then return end
    if eye then
      local dx, dy, dz = a.x - eye[1], (a.y or 0) - eye[2], a.z - eye[3]
      if dx * dx + dy * dy + dz * dz >= M.FAR * M.FAR then return end
    end
    out[#out + 1] = { a = a, player = player }
  end
  if f.player and not f.playerHidden then add(f.player, true) end
  for _, n in ipairs(f.npcs or {}) do add(n, false) end
  return out
end

-- (pure) each caster's light: the room's (lx, ly, lz) for all, else follow light 0 over the player / 1 over the first
-- other caster; returns the list with c.light = { x, y, z, key }
function M.assignLights(list, rlx, rly, rlz)
  if rlx then
    local L = { rlx, rly, rlz, "room" }
    for _, c in ipairs(list) do c.light = L end
    return list
  end
  local f0, f1
  for _, c in ipairs(list) do
    if c.player then
      f0 = f0 or { c.a.x, M.FOLLOW_Y, c.a.z, "follow0" }
      c.light = f0
    else
      f1 = f1 or { c.a.x, M.FOLLOW_Y, c.a.z, "follow1" }
      c.light = f1
    end
  end
  return list
end

-- (pure) the slots: same light, within 70 units of the slot's first member, at most PER_SLOT members, SLOTS slots
function M.groupsOf(list)
  local groups = {}
  for _, c in ipairs(list) do
    local home
    for _, g in ipairs(groups) do
      local f = g[1].a
      local dx, dz, dy = c.a.x - f.x, c.a.z - f.z, (c.a.y or 0) - (f.y or 0)
      if g.light == c.light and #g < M.PER_SLOT and dx * dx + dy * dy + dz * dz < M.GROUP_D2 then home = g; break end
    end
    if not home and #groups < M.SLOTS then home = { light = c.light }; groups[#groups + 1] = home end
    if home then home[#home + 1] = c end
  end
  return groups
end

-- (pure) a group's aim: the mean of its members' centres and the radius holding every member's box + MARGIN
function M.aimOf(g)
  local sx, sy, sz, n = 0, 0, 0, 0
  for _, c in ipairs(g) do
    local x, y, z = M.boundOf(c.a)
    sx, sy, sz, n = sx + x, sy + y, sz + z, n + 1
  end
  if n == 0 then return nil end
  local cx, cy, cz = sx / n, sy / n, sz / n
  local r = 0
  for _, c in ipairs(g) do
    local x, y, z, h = M.boundOf(c.a)
    local dx, dy, dz = x - cx, y - cy, z - cz
    r = math.max(r, math.sqrt(dx * dx + dy * dy + dz * dz) + h)
  end
  return cx, cy, cz, r + M.MARGIN
end

-- the preset: none on SHADOWS = OFF (nil); the texture size (256 on a phone)
function M.wanted()
  local okG, Gfx = pcall(require, "src.colosseum.render.gfx.Gfx")
  if not okG or Gfx.disabled then return nil end
  local ok, eff = pcall(Gfx.eff)
  if not ok or type(eff) ~= "table" or eff.shadows == "off" or eff.shadows == nil then return nil end
  local okC, caps = pcall(Gfx.caps)
  if okC and caps and caps.phone then return M.PHONE_RES end
  return M.RES
end

local function isXd(f)
  local sc = f and f.scripts
  local XS = package.loaded["src.xd.XdFieldScripts"]
  return sc ~= nil and XS ~= nil and getmetatable(sc) == XS
end
M.isXd = isXd

M.SHADER_CELL = [[
uniform vec2 cells[16];
uniform float ncell;
uniform vec2 ownc;
]]

local gpu -- { sh, mesh } or false
local pool = {}
local function res()
  if gpu == nil then
    gpu = false
    local X77 = require("src.xd.Xd77BattlerShadow")
    -- Xd77's projector + the cell test (each decal keeps the floor nearest its own shadow centre)
    local src = X77.SHADER:gsub("uniform float shade;", "uniform float shade;\n" .. M.SHADER_CELL, 1)
      :gsub("vec4 p = lightVp %* vec4%(vW, 1%.0%);", "float dOwn = distance(vW.xz, ownc);\n    for (int i = 0; i < 16; i++) { if (float(i) >= ncell) break; if (distance(vW.xz, cells[i]) < dOwn - 0.001) discard; }\n    vec4 p = lightVp * vec4(vW, 1.0);", 1)
    local ok, sh = pcall(love.graphics.newShader, require("src.render.ClipSpaceCompat").shader(src))
    if not ok then M.lastError = tostring(sh); return nil end
    local mesh = love.graphics.newMesh({ { "VertexPosition", "float", 3 } },
      { { -1, 0, -1 }, { 1, 0, -1 }, { 1, 0, 1 }, { -1, 0, 1 } }, "fan", "dynamic")
    gpu = { sh = sh, mesh = mesh }
  end
  return gpu or nil
end

local function canvasAt(i, size)
  local c = pool[i]
  if c and c:getWidth() == size then return c end
  local ok, nc = pcall(love.graphics.newCanvas, size, size, { dpiscale = 1 })
  if not ok then M.lastError = tostring(nc); return nil end
  pool[i] = nc
  return nc
end

local flagged = setmetatable({}, { __mode = "k" }) -- actors this module opted out of the blob / shadow map
local function setFlags(now)
  for a in pairs(flagged) do
    if not now[a] then a.noBlob16, a.noCast77 = nil, nil; flagged[a] = nil end
  end
  for a in pairs(now) do
    if not flagged[a] and (a.noBlob16 or a.noCast77) then now[a] = nil -- someone else's flags: left alone
    else a.noBlob16, a.noCast77 = true, true; flagged[a] = true end
  end
end
M._flagged = flagged

local function eyeOf(f)
  local v = f.viewMat
  if type(v) ~= "table" then return nil end
  local GM = require("src.colosseum.render.gfx.GfxMath")
  local iv = GM.inverse(v)
  return iv and { iv[4], iv[8], iv[12] } or nil
end

-- the frame's groups rendered from their lights (inside Gfx.bind, before the field clears and draws) -> f._fshadow1
function M.prepare(f)
  local prev = f._fshadow1
  f._fshadow1 = nil
  local size = M.wanted()
  if not (M.ON and size and isXd(f)) then setFlags({}); return nil end
  local b = res()
  if not b then setFlags({}); return nil end
  local t0 = love.timer.getTime()
  M.frameNo = (M.frameNo or 0) + 1
  if size == M.PHONE_RES and M.PHONE_EVERY > 1 and prev and M.frameNo % M.PHONE_EVERY ~= 0 then -- a phone: the silhouettes every 2nd frame (the decals keep their own light matrix: a one-frame lag)
    f._fshadow1 = prev
    M.stats.ms = (love.timer.getTime() - t0) * 1000
    return prev
  end
  local GM = require("src.colosseum.render.gfx.GfxMath")
  local X77 = require("src.xd.Xd77BattlerShadow")
  if f._fs1rec ~= f.rec or not f._fs1t or t0 - f._fs1t > M.LIGHT_REFRESH then -- the room's light looked up twice a second (a script may move it: XdLight1)
    local rec
    pcall(function() rec = require("src.colosseum.render.gfx.GfxLights").forOwner(f, "field") end)
    local lx, ly, lz = M.roomLight(rec)
    f._fs1light = lx and { lx, ly, lz } or false
    f._fs1rec, f._fs1t = f.rec, t0
  end
  local rl = f._fs1light
  local list = M.assignLights(M.castersOf(f, eyeOf(f)), rl and rl[1], rl and rl[2], rl and rl[3])
  local groups = M.groupsOf(list)
  local Gfx = package.loaded["src.colosseum.render.gfx.Gfx"]
  local st = Gfx and Gfx.frame
  local keepIn = st and st.inShadow
  if st then st.inShadow = true end -- the shadow pass's plain draw (CmdlMesh: no variant; skinned models keep this frame's pose)
  local g = love.graphics
  local out, now, nc = {}, {}, 0
  for gi, grp in ipairs(groups) do
    local L = grp.light
    local cx, cy, cz, r = M.aimOf(grp)
    local lvp, lv
    if cx then lvp, lv = X77.lightCamera(GM, L[1], L[2], L[3], cx, cy, cz, r) end
    local tex = lvp and canvasAt(gi, size)
    if tex then
      g.push("all")
      local ok, e = pcall(function()
        g.setCanvas({ tex, depth = true })
        g.clear(0, 0, 0, 0, false, 1)
        g.setColor(1, 1, 1, 1)
        g.setShader()
        for _, c in ipairs(grp) do c.a:draw(lvp, lv, { flipY = -1, texMatrix = true, noCull = true }) end
      end)
      g.pop()
      if ok then
        local item = { tex = tex, lvp = lvp, members = {}, light = L }
        local hmax = 0
        for _, c in ipairs(grp) do
          local x, y, z, h = M.boundOf(c.a)
          local fy = (c.a.y or 0) + M.LIFT
          local sx, _, sz, t = S76().project(L[1], L[2], L[3], x, y, z, fy)
          if sx and M.AIR29 and not M.onFloor29(f, c.a) then now[c.a] = true; sx = nil; M.stats.air29 = (M.stats.air29 or 0) + 1 end -- xdopen29: an airborne caster: no decal at its feet (M.AIR29), still opted out of the blob / shadow map
          if sx then
            item.members[#item.members + 1] = { sx = sx, sz = sz, fy = fy, a = c.a }
            hmax = math.max(hmax, h * t * 1.6)
            now[c.a] = true
            nc = nc + 1
          end
        end
        item.h = hmax * 1.5 -- every decal reaches past its cell (cells cover each other's silhouettes)
        out[#out + 1] = item
      else
        M.lastError = tostring(e)
      end
    end
  end
  if st then st.inShadow = keepIn end
  setFlags(now)
  f._fshadow1 = out
  M.stats.casters, M.stats.groups, M.stats.frames = nc, #out, M.stats.frames + 1
  M.stats.light = groups[1] and groups[1].light[4] or "-"
  M.stats.ms = (love.timer.getTime() - t0) * 1000
  return out
end

-- the decals (inside Gfx._finish: the scene canvas and its depth still bound)
function M.drawDecals(f, vp)
  local list = f._fshadow1
  if not (list and #list > 0 and vp) then return end
  local b = res()
  if not b then return end
  local t0 = love.timer.getTime()
  local GM = require("src.colosseum.render.gfx.GfxMath")
  local g = love.graphics
  g.push("all")
  local ok, e = pcall(function()
    g.setShader(b.sh)
    g.setDepthMode("lequal", false)
    g.setBlendMode("alpha")
    g.setMeshCullMode("none")
    b.sh:send("viewProj", "row", GM.rows(vp))
    b.sh:send("flipY", -1)
    b.sh:send("shade", 1 - S76().DARK)
    for _, item in ipairs(list) do
      b.sh:send("lightVp", "row", GM.rows(item.lvp))
      b.sh:send("sil", item.tex)
      local cells = {}
      for i, m in ipairs(item.members) do cells[i] = { m.sx, m.sz } end
      for i = #cells + 1, 16 do cells[i] = { 1e9, 1e9 } end
      b.sh:send("cells", unpack(cells, 1, 16))
      b.sh:send("ncell", #item.members)
      local h = item.h
      for _, m in ipairs(item.members) do
        b.sh:send("ownc", { m.sx, m.sz })
        b.mesh:setVertices({ { m.sx - h, m.fy, m.sz - h }, { m.sx + h, m.fy, m.sz - h }, { m.sx + h, m.fy, m.sz + h }, { m.sx - h, m.fy, m.sz + h } })
        g.draw(b.mesh)
        M.stats.draws = M.stats.draws + 1
      end
    end
  end)
  g.pop()
  if not ok then M.lastError = tostring(e) end
  M.stats.ms = M.stats.ms + (love.timer.getTime() - t0) * 1000
end

function M.hudLine()
  local s = M.stats
  return ("xdshadow1: on %s casters %d groups %d light %s ms %.2f draws %d frames %d err %s"):format(tostring(M.ON),
    s.casters, s.groups, tostring(s.light), s.ms, s.draws, s.frames, tostring(M.lastError))
end

function M.install()
  if M._installed then return end
  M._installed = true
  local Gfx = require("src.colosseum.render.gfx.Gfx")
  local oBind = Gfx.bind
  function Gfx.bind(owner, kind, ...)
    local r = { oBind(owner, kind, ...) }
    if kind == "field" and type(owner) == "table" and Gfx.frame and Gfx.frame.owner == owner then
      local ok, e = pcall(M.prepare, owner)
      if not ok then M.lastError = tostring(e); owner._fshadow1 = nil end
    elseif kind == "field" and type(owner) == "table" then
      owner._fshadow1 = nil
      if not Gfx.frame then setFlags({}) end -- the graphics settings off: the port's own picture
    end
    return unpack(r)
  end
  local oFinish = Gfx._finish
  function Gfx._finish(st, vp, view, ...)
    if st and st.kind == "field" and st.owner and st.owner._fshadow1 then
      local ok, e = pcall(M.drawDecals, st.owner, vp)
      if not ok then M.lastError = tostring(e) end
    end
    return oFinish(st, vp, view, ...)
  end
end

return M
