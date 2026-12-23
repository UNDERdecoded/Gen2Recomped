-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD ROUND 36 (XD-CHAMBER, -- xd36c): THE PURIFY CHAMBER'S OWN SCREEN, drawn from the player's disc (no game
-- data here: every model, camera, window, picture part and line comes from the cache at run time).
--
-- READ (docs/xd/FORMATS.md "Round 36 (XD-CHAMBER)"; the Dolphin reference: kit scratch_claude/xd/chamber1):
--   * the HOLOGRAM: hologram_menu_d's r_hole_rl (the round stage: four ring pads at radius 45 - joints 38 .. 41 - and the
--     raised middle), seen through its own cameras: cam_r_hole_rl_loop (the overview), cam_r_hole_rl_start (20 frames:
--     from straight above down to the overview - the way in), cam_r_hole_rl_rl_start (240 frames: up and into the tunnel -
--     the ceremony's way in) and cam_r_hole_rl_rl_loop (fov 25: the close look at a pad). The stage's own clips play.
--   * the EDIT screen ("SET ARRANGEMENT"): relivehall_menu's relive_csr seen through cam_relive_csr (the blue circuit
--     backdrop with the black hole), start.dol's window 0x67 (its picture parts: relivehall_menu's uv_rlv_bg_01 / num_00 /
--     csr_00 / catch_cursor), the nine SETS' strip 0x72 (the digits, each SET's TEMPO / heart bars) and the SET box 0x71
--     (moved over the chosen SET's digit), the PC through the PC box screen's own windows (Xd27Pc).
--   * the words: relivehall_menu's table (53519 ..; EDIT / SWITCH / CANCEL 53556 .., "What shall I do with this" 53520,
--     MOVE / SUMMARY / CANCEL, the questions 53595 / 53596, 53597 / 53598, SET ARRANGEMENT 53601, BACK 53594 ...).
--   * the song stm_bgm_relivehall while the screen is up.
-- RECONSTRUCTED (the chamber module's code is not read past the step / tempo functions; Dolphin measured instead): which
-- pad a member stands on (the Shadow POKeMON on the far pad, the ring on the others in order), the command window's
-- frame (window 0x35's nine-slice grown to three rows), the edit screen's node circle and cursor, the hologram look of
-- the ring (a pale additive pass), the Shadow POKeMON's aura (a violet pass), the SWITCH row (to the next SET in use).
-- The rule (TEMPO, steps, purification) stays Xd20Chamber's (XD-STORY's); this module only shows / drives it.

local M = { ON = true }
M.ARCH = { holo = "hologram_menu_d", csr = "relivehall_menu" }
M.MODEL = { holo = "r_hole_rl", csr = "relive_csr" }
M.CAM = { holo = "cam_r_hole_rl_loop", inn = "cam_r_hole_rl_start", dive = "cam_r_hole_rl_rl_start", close = "cam_r_hole_rl_rl_loop", csr = "cam_relive_csr" }
M.WIN = { edit = 0x67, box = 0x71, strip = 0x72, frame = 0x35 }
M.TXT = { edit = 53556, switch = 53557, cancel = 53558, what = 53520, move = 53526, summary = 53523, cancel2 = 53524, rotate = 53522, place = 53525,
  holding = 53531, set = 53533, tempo = 53534, purify = 53535, flow = 53536, pc = 53539, contEdit = 53595, contView = 53596,
  ring = 53597, toPc = 53598, arrange = 53601, setN = 53591, lv = 53592, back = 53594, ready = 53553 }
M.SONG = "stm_bgm_relivehall"
M.SHADOW_PAD = 0                 -- the Shadow POKeMON stands on the group's middle (y 40; Dolphin: above the ring's centre)
M.STAGE_CLIP = 3                 -- the stage's 119-frame loop
-- RECONSTRUCTED (fitted to Dolphin's overview, kit chamber1 tools/fitcam.py: four pads + the middle, 8 px rms): the
-- overview's camera - eye (0, 41.8, 125) on the stage's middle, fov 45 (cam_r_hole_rl_loop's (0, 93.3, 140.7) frames the
-- ring 1.3 x smaller and 15 degrees higher than the game shows); every POKeMON stands MON_H units tall
M.OVERVIEW = { 0, 41.8, 125.0, 0, 0, 0, 45 }
M.MON_H = 10.5
M.PALE = { 0.85, 0.95, 0.9, 1 } -- RECONSTRUCTED: the hologram's washed-out look of the ring (an additive pass; Dolphin)
M.MID_Y = 16.7 -- the middle column's top joint (each group's joint on the axis at y 16.7; Dolphin: the Shadow POKeMON's feet)
M.DIGIT_X = { 45, 111, 176, 241, 309, 375, 442, 507, 574 } -- window 0x72's digit elements (x)
M.BOX_DX = -41                   -- window 0x71's box against its digit (0x71's frame at 4 over digit 1 at 45)
M.FADE = 0.25
M.stats = { opened = 0, holo = 0, edit = 0, pick = 0, placed = 0, cer = 0, models = 0 }

local function C() return require("src.xd.Xd20Chamber") end
local function W() return require("src.xd.Xd21Win") end
local function H() return require("src.xd.Xd20Menu") end

-- ---- pure parts ---------------------------------------------------------------------------------------
-- (pure) the pad each member of a set stands on: { shadow = pad, ring = { pad, ... } } (pads 1..4 of M.PADS)
function M.padsOf(set)
  local out = { ring = {}, group = math.max(1, math.min(4, #(set and set.normals or {}))) }
  if set and set.shadow then out.shadow = "mid" end
  for i = 1, math.min(#(set and set.normals or {}), 4) do out.ring[i] = i end
  return out
end
-- (pure) the edit screen's node spots (640 x 480): the middle and n ring spots round it (n = members, + 1 free while
-- there is room), the first one at the top, clockwise (Dolphin: 2 members at the top and the bottom)
M.NODE_C = { 320, 278 }
M.NODE_R = 92
function M.nodes(n, hold)
  local t = { { x = M.NODE_C[1], y = M.NODE_C[2], mid = true } }
  local k = math.min(4, n + ((hold and n < 4) and 1 or 0))
  if k == 0 then k = 1 end
  for i = 1, k do
    local a = -math.pi / 2 + (i - 1) * 2 * math.pi / k
    t[#t + 1] = { x = M.NODE_C[1] + math.cos(a) * M.NODE_R, y = M.NODE_C[2] + math.sin(a) * M.NODE_R, ring = i }
  end
  return t
end
-- (pure) the heart bar's five cells lit by the gauge (XD's 5-cell gauge: Xd20Menu.heartLevel's cut)
function M.heartCells(m)
  if not (m and m.shadow and not m.purified) then return 0 end
  local mx = m.heartMax or 0
  if mx <= 0 then return 0 end
  return math.max(0, math.min(5, math.ceil(5 * (m.heart or 0) / mx)))
end
-- (pure) TEMPO as the wedge's fraction (the BEST CIRCLE fills it)
function M.tempoFrac(t) return math.max(0, math.min(1, (t or 0) / C().BEST)) end
-- (pure) is a set's Shadow POKeMON ready (heart open)?
function M.ready(set) return set and set.shadow and not set.shadow.purified and (set.shadow.heart or 0) <= 0 and true or false end

-- ---- the cache's pieces ---------------------------------------------------------------------------------
local function rowOf(f, archive, name)
  for _, m in ipairs(f.index and f.index.models or {}) do if m.archive == archive and m.name == name then return m end end
end
function M.camera(f, name)
  f._x36cams = f._x36cams or (function()
    local ok, d = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_cameras.lua")
    local t = {}
    for _, c in pairs(ok and type(d) == "table" and d or {}) do if type(c) == "table" and c.name then t[c.name] = c end end
    return t
  end)()
  return f._x36cams[name]
end
function M.actor(f, archive, name)
  f._x36act = f._x36act or {}
  local key = archive .. "/" .. name
  if f._x36act[key] ~= nil then return f._x36act[key] or nil end
  local rec = rowOf(f, archive, name)
  local A = require("src.colosseum.field.FieldActor")
  local ok, m = false, nil
  if rec then ok, m = pcall(A.model, f, rec) end
  if not (ok and m and m.mesh) then f._x36act[key] = false; return nil end
  -- (the material clip k follows the joint clip k at the same frame: MatAnim's own setPose wrap)
  local a = A.new(m, nil, 0, 0, 0, 0)
  a.clip, a.frame = false, 0
  f._x36act[key] = a
  return a
end
function M.available(f)
  return f and f.index and rowOf(f, M.ARCH.holo, M.MODEL.holo) ~= nil and M.camera(f, M.CAM.holo) ~= nil
end
-- a POKeMON's .pkx model (species) with its idle clip
function M.mon(f, species)
  f._x36mon = f._x36mon or {}
  if f._x36mon[species] ~= nil then return f._x36mon[species] or nil end
  local okD, d = pcall(require("src.xd.XdBattle").data, f)
  local pk = okD and d and d.pkx
  local archive = pk and pk.species and pk.species[species]
  local S = require("src.colosseum.field.FieldSummary17")
  local rec = archive and S.record(f, archive)
  local A = require("src.colosseum.field.FieldActor")
  local ok, m = false, nil
  if rec then ok, m = pcall(A.model, f, rec) end
  if not (ok and m and m.mesh) then f._x36mon[species] = false; return nil end
  local a = A.new(m, nil, 0, 0, 0, 0)
  local info = pk.models and pk.models[archive]
  local r0 = info and info.mot and info.mot[0]
  local idle = r0 and r0.a and r0.a[1]
  local ci = (idle and m.anims and idle + 1 <= #m.anims.clips) and idle + 1 or A.roleClip(m, nil, "idle")
  a.clip, a.frame = A.clip(m, ci) or false, 0
  a.archive = archive
  f._x36mon[species] = a
  M.stats.models = M.stats.models + 1
  return a
end

-- ---- the hologram render -------------------------------------------------------------------------------
local IDENT = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }
-- opts: cam (name), camFrame, clip (stage clip), frame (stage frame), set, f, time, hide (member to skip), only (draw just
-- this member at the middle), colour = { member = {r, g, b, add} }; returns the canvas and the view-projection matrix
function M.renderHolo(f, w, h, opts)
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local E = require("src.colosseum.EventCamera")
  f._x36cv = f._x36cv or {}
  local cv = f._x36cv[w .. "x" .. h]
  if not cv then cv = g.newCanvas(w, h, { dpiscale = 1 }); cv:setFilter("linear", "linear"); f._x36cv[w .. "x" .. h] = cv end
  local stage = M.actor(f, M.ARCH.holo, M.MODEL.holo)
  local cam = M.camera(f, opts.cam or M.CAM.holo)
  local ex, ey, ez, ax, ay, az, fov = 0, 93, 140, 0, 0.6, 1.1, 45
  if cam then ex, ey, ez, ax, ay, az, fov = E.at(cam, math.max(0, math.min(cam.frames or 0, opts.camFrame or 0))) end
  if (opts.cam or M.CAM.holo) == M.CAM.holo and M.OVERVIEW then ex, ey, ez, ax, ay, az, fov = unpack(M.OVERVIEW) end
  if opts.camAt then ex, ey, ez, ax, ay, az, fov = unpack(opts.camAt) end
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  local proj = MM.perspective(math.rad(fov or 45), w / h, 0.5, 20000)
  local vp = MM.mul4(proj, view)
  g.push("all")
  g.origin(); g.setScissor()
  g.setCanvas({ cv, depth = true })
  g.clear(0, 0, 0, 1, true, 1)
  local set = opts.set
  local n = math.min(4, #(set and set.normals or {}))
  local pads = { ring = {} }
  if stage then
    local A = require("src.colosseum.field.FieldActor")
    local G = M.groups(stage)
    stage.m.mesh._x36hide = G and G.hideFor(n) or nil
    stage.clip = A.clip(stage.m, opts.clip or M.STAGE_CLIP) or false
    stage.frame = stage.clip and (opts.frame or 0) % math.max(1, stage.clip.frames) or 0
    stage.facing = opts.spin or M.spin(opts.time or 0)
    if opts.stageTint then local t = opts.stageTint; g.setColor(t[1] / 128, t[2] / 128, t[3] / 128, 1) else g.setColor(1, 1, 1, 1) end
    pcall(stage.draw, stage, vp, view, { flipY = -1, texMatrix = true })
    local sk = stage.m.mesh.skin and stage.m.mesh.skin.skeleton
    local wm = stage:world()
    local function at(j)
      local wj = sk and sk.world[j]
      if not wj then return nil end
      local x, y, z = wj[4], wj[8], wj[12]
      return { wm[1] * x + wm[2] * y + wm[3] * z + wm[4], wm[5] * x + wm[6] * y + wm[7] * z + wm[8], wm[9] * x + wm[10] * y + wm[11] * z + wm[12] }
    end
    local grp = G and G.list[math.max(1, n)]
    for i, j in ipairs(grp and grp.pads or {}) do pads.ring[i] = at(j) end
    pads.mid = grp and grp.mid and at(grp.mid) or { 0, M.MID_Y, 0 }
    stage.m.mesh._x36hide = nil
  end
  local list = {}
  if set and set.shadow and opts.hide ~= set.shadow then list[#list + 1] = { m = set.shadow, p = pads.mid, shadow = true } end
  -- xd36c2: the facing byte (+0x3D4, ROTATE) turns the RING round the Shadow POKeMON: member face + k stands on pad 1 + k, the
  -- faced one on pad 1, which the Shadow POKeMON faces (Dolphin, kit chamber1 frames/f0 .. f3: the byte 0 .. 3 moves the members
  -- one pad each; the Shadow POKeMON keeps the stage's own direction and turns with the stage)
  local nr = #pads.ring
  local face = math.max(1, math.min(set and set.face or 1, math.max(1, n)))
  for i, m in ipairs(set and set.normals or {}) do
    local pi = nr > 0 and ((i - face) % nr) + 1 or nil
    if m ~= opts.hide and pi and pads.ring[pi] then list[#list + 1] = { m = m, p = pads.ring[pi] } end
  end
  if opts.only then list = { { m = opts.only, p = pads.mid, shadow = false } } end
  for _, it in ipairs(list) do
    local a = it.p and M.mon(f, it.m.species)
    if a then
      a.x, a.y, a.z = it.p[1], it.p[2] + (opts.lift or 0), it.p[3]
      -- xd36c2: NO camera facing. The members stand on the turning stage: a ring member faces the middle, the Shadow
      -- POKeMON faces the member its SET's facing byte names (+0x3D4, ROTATE) - both turn with the stage (the pads'
      -- positions already carry the turn). RECONSTRUCTED from Dolphin (the module's placement code is not read).
      local tx, tz = 0, 0
      if it.shadow then
        local fp = pads.ring[1] -- the faced member's pad (above)
        if fp then tx, tz = fp[1], fp[3] else tx, tz = a.x + math.sin(math.rad(stage and stage.facing or 0)), a.z + math.cos(math.rad(stage and stage.facing or 0)) end
      end
      a.facing = (opts.faceYaw and opts.faceYaw(it)) or math.deg(math.atan2(tx - a.x, tz - a.z))
      if a.clip then a.frame = ((opts.time or 0) * 60 * 0.5) % math.max(1, a.clip.frames) end
      local col = opts.colour and opts.colour[it.m]
      local rec = a.m.rec
      local hgt = rec and rec.bmax and rec.bmin and (rec.bmax[2] - rec.bmin[2]) or 0
      a.scale36 = opts.native and 1 or ((hgt > 0.01) and M.MON_H / hgt or 1)
      if not a._x36world then -- the hologram shows every POKeMON at one height (Dolphin: EEVEE, WOOPER, MAREEP, TEDDIURSA alike)
        a._x36world = true
        local ow = a.world
        a.world = function(self) local w0 = ow(self); local k = self.scale36 or 1; if k == 1 then return w0 end
          return { w0[1] * k, w0[2] * k, w0[3] * k, w0[4], w0[5] * k, w0[6] * k, w0[7] * k, w0[8], w0[9] * k, w0[10] * k, w0[11] * k, w0[12], 0, 0, 0, 1 } end
      end
      g.setColor(1, 1, 1, 1)
      pcall(a.draw, a, vp, view, { flipY = -1, texMatrix = true })
      if it.shadow and opts.tint then pcall(require("src.colosseum.battle.fx.Tint4").apply, a, vp, opts.tint) end
      local isShadow = it.shadow and it.m.shadow and not it.m.purified and (it.m.heart or 0) > 0
      local add = col or (isShadow and { 0.55, 0.35, 0.75, 0.8 + 0.2 * math.sin((opts.time or 0) * 5) }) or (not opts.solid and not it.shadow and M.PALE) or nil
      if add then -- the hologram's pale pass (ring) / the Shadow POKeMON's violet aura (RECONSTRUCTED look): Tint4's colour passes (128 = unchanged)
        local k = add[4] or 1
        pcall(require("src.colosseum.battle.fx.Tint4").apply, a, vp, { 128 + 127 * add[1] * k, 128 + 127 * add[2] * k, 128 + 127 * add[3] * k })
        g.setBlendMode("alpha")
      end
      it.a = a
    end
  end
  if opts.extra then g.setColor(1, 1, 1, 1); pcall(opts.extra, vp, view) end
  g.setCanvas(); g.pop()
  g.setColor(1, 1, 1, 1)
  M.stats.holo = M.stats.holo + 1
  return cv, vp, pads, list
end

-- (pure) the stage's turn (degrees) at t seconds: RECONSTRUCTED from Dolphin (the ring turns about 12 degrees a second;
-- r_hole_rl's own clips do not turn it - the module does)
M.SPIN = -12.9 -- xd36c2: Dolphin's full revolution (kit chamber1 frames/frev): one turn in about 28 s, a member going right -> front
function M.spin(t) return ((t or 0) * M.SPIN) % 360 end

-- r_hole_rl's PAD GROUPS: the stage holds one group of pads for each count of ring members (1 .. 4: a pad at radius 45,
-- two opposite, three at 120 degrees, four at 90) under one parent each, every group with its own middle (a joint at
-- y 40 on the axis); the game shows the group of the SET's count. Found from the rest pose (the pads: joints at radius
-- 45 on the floor; the group: the pads' ancestor under the stage's common ancestor). hideFor(n) = the joints of the
-- other groups (their skinning collapsed while drawn).
function M.groups(stage)
  local m = stage and stage.m
  if not (m and m.mesh and m.mesh.skin) then return nil end
  if m._x36g ~= nil then return m._x36g or nil end
  local sk = m.mesh.skin.skeleton
  local joints = sk.joints
  sk:pose(nil, 0)
  local function chain(j) local t = {}; local x = j; local n = 0; while x and x > 0 and n < 64 do t[#t + 1] = x; x = joints[x].parent; n = n + 1 end; return t end
  local pads = {}
  for j = 1, sk.n do
    local w = sk.world[j]
    local r = math.sqrt(w[4] * w[4] + w[12] * w[12])
    if math.abs(r - 45) < 1.5 and math.abs(w[8]) < 1 then pads[#pads + 1] = j end
  end
  -- the common ancestor of every pad; each pad's group root = its ancestor right under it
  local common
  if #pads > 0 then
    local first = chain(pads[1])
    for _, c in ipairs(first) do
      local all = true
      for _, p in ipairs(pads) do local found = false; for _, x in ipairs(chain(p)) do if x == c then found = true; break end end; if not found then all = false; break end end
      if all then common = c; break end
    end
  end
  local roots, byRoot = {}, {}
  for _, p in ipairs(pads) do
    local ch = chain(p)
    local root
    for i, x in ipairs(ch) do if ch[i + 1] == common then root = x; break end end
    if root then
      if not byRoot[root] then byRoot[root] = { root = root, pads = {}, at = {} }; roots[#roots + 1] = byRoot[root] end
      local w = sk.world[p]
      local key = ("%d,%d"):format(math.floor(w[4] + 0.5), math.floor(w[12] + 0.5)) -- a pad's several joints count once
      if not byRoot[root].at[key] then byRoot[root].at[key] = true; table.insert(byRoot[root].pads, p) end
    end
  end
  local G = { list = {}, roots = roots }
  for _, gr in ipairs(roots) do
    -- the group's joints (the root's subtree) and its middle (on the axis, highest up to 40)
    gr.set = {}
    for j = 1, sk.n do for _, x in ipairs(chain(j)) do if x == gr.root then gr.set[j] = true; break end end end
    local best
    for j in pairs(gr.set) do local w = sk.world[j]; if math.abs(w[4]) < 0.5 and math.abs(w[12]) < 0.5 and math.abs(w[8] - M.MID_Y) < 3 then best = best or j end end
    gr.mid = best
    -- the pads in order: the front one (largest z) first, then round the circle
    table.sort(gr.pads, function(a, b)
      local wa, wb = sk.world[a], sk.world[b]
      return (math.atan2(wa[4], wa[12]) % (2 * math.pi)) < (math.atan2(wb[4], wb[12]) % (2 * math.pi))
    end)
    local k = #gr.pads
    if k >= 1 and k <= 4 and not G.list[k] then G.list[k] = gr end
  end
  function G.hideFor(n)
    local keep = G.list[math.max(1, n)]
    local hide = {}
    local k = keep and #keep.pads or 0
    for _, gr in ipairs(G.roots) do if #gr.pads ~= k then for j in pairs(gr.set) do hide[j] = true end end end -- xd36c2: every subtree of another count (pads and their glows: several roots per count)
    return hide
  end
  -- xd36c2: the pose hides the other groups by their joints' SCALE (Skeleton.chanHook: channels 7 .. 9 = 0 before the
  -- world matrices: the subtree collapses whatever its vertices are bound to; r1's palette zeroing missed them)
  if not sk._x36wrap then
    sk._x36wrap = true
    local mesh = m.mesh
    local prev = sk.chanHook
    sk.chanHook = function(self, chan, ...)
      if prev then pcall(prev, self, chan, ...) end
      local hide = mesh._x36hide
      if hide then for j in pairs(hide) do local c = chan[j]; if c then c[7], c[8], c[9] = 1e-4, 1e-4, 1e-4 end end end
    end
  end
  m._x36g = (#roots > 0) and G or false
  return m._x36g or nil
end

-- xd36c2: a member's small 3D picture (its own .pkx model and idle clip, front on, transparent behind) for the edit screen
function M.icon(f, m, cx, cy, r, t)
  local a = M.mon(f, m.species)
  if not a then return false end
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local px = math.max(16, math.floor(r * 2))
  f._x36icv = f._x36icv or {}
  local cv = f._x36icv[px]
  if not cv then cv = g.newCanvas(px, px, { dpiscale = 1 }); f._x36icv[px] = cv end
  local rec = a.m.rec
  local h = rec and rec.bmax and (rec.bmax[2] - rec.bmin[2]) or 5
  local cyw = rec and rec.bmax and (rec.bmax[2] + rec.bmin[2]) / 2 or 2.5
  local d = h * 1.9
  local view = MM.lookAt(0, cyw + h * 0.15, d, 0, cyw, 0)
  local proj = MM.perspective(math.rad(35), 1, 0.05, 500)
  a.x, a.y, a.z, a.facing = 0, 0, 0, 25
  local k0 = a.scale36; a.scale36 = 1
  if a.clip then a.frame = ((t or 0) * 30) % math.max(1, a.clip.frames) end
  g.push("all"); g.origin(); g.setScissor()
  g.setCanvas({ cv, depth = true }); g.clear(0, 0, 0, 0, true, 1)
  g.setColor(1, 1, 1, 1)
  pcall(a.draw, a, MM.mul4(proj, view), view, { flipY = -1, texMatrix = true })
  g.setCanvas(); g.pop()
  a.scale36 = k0
  g.setColor(1, 1, 1, 1)
  g.draw(cv, cx - px / 2, cy - px / 2)
  return true
end

-- the edit screen's backdrop: relive_csr through cam_relive_csr
function M.renderCsr(f, w, h)
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local E = require("src.colosseum.EventCamera")
  f._x36cv2 = f._x36cv2 or {}
  local cv = f._x36cv2[w .. "x" .. h]
  if not cv then cv = g.newCanvas(w, h, { dpiscale = 1 }); f._x36cv2[w .. "x" .. h] = cv end
  local a = M.actor(f, M.ARCH.csr, M.MODEL.csr)
  local cam = M.camera(f, M.CAM.csr)
  g.push("all"); g.origin(); g.setScissor()
  g.setCanvas({ cv, depth = true })
  g.clear(0, 0, 0, 1, true, 1)
  if a and cam then
    local ex, ey, ez, ax, ay, az, fov = E.at(cam, 0)
    local view = MM.lookAt(ex, ey, ez, ax, ay, az)
    local proj = MM.perspective(math.rad(fov or 41.5), w / h, 0.1, 20000)
    g.setColor(1, 1, 1, 1)
    pcall(a.draw, a, MM.mul4(proj, view), view, { flipY = -1, texMatrix = true })
  end
  g.setCanvas(); g.pop()
  return cv
end

-- ---- the screen ------------------------------------------------------------------------------------------
local S = {}
S.__index = S
M.Screen = S

function M.new(ch)
  local f = ch.f
  local self = setmetatable({ ch = ch, f = f, st = ch.st, k = 1, mode = "holo", t = 0, fade = 1, sel = 1, cur = 1, ques = nil }, S)
  self.ui = (function() local ok, u = pcall(function() return require("src.xd.Xd7Ui").get(f) end); return ok and u or nil end)()
  self.doc = W().doc(f.cache)
  self.text = ch.text or {}
  M.stats.opened = M.stats.opened + 1
  self:song(M.SONG)
  return self
end

function S:msg(id, fb)
  local s = self.text[id]
  if not s or s == "" then local okL, t = pcall(H().label, self.f, id, fb); s = okL and t or fb end
  s = tostring(s or fb or ""):gsub("\1\7", ""):gsub("\1%z", " "):gsub("\1.", "")
  return s
end
function S:fill(id, name, fb)
  local s = self.text[id] or fb or ""
  s = s:gsub("\0012", name or ""):gsub("\1%z", "\n"):gsub("\1\3", "\n"):gsub("\1\7", ""):gsub("\1.", "")
  return s
end
function S:song(name)
  pcall(function()
    local Mu = require("src.xd.XdMusic")
    if not self.prevSong then self.prevSong = tonumber(tostring(Mu.status()):match("%(sound (%d+)")) or false end
    local d = require("src.xd.Xd5Import").load(self.f.cache)
    local id = require("src.xd.Xd27Ceremony").soundByName(d, name)
    if id then Mu.play(self.f.cache, id) end
  end)
end
function S:leave()
  local ch = self.ch
  pcall(function() require("src.xd.XdState").save(self.st) end)
  if self.prevSong then pcall(require("src.xd.XdMusic").play, self.f.cache, self.prevSong) end
  ch.phase, ch.closed = "out", true
  if ch.onClose then ch.onClose(ch) end
end
function S:sfx(what) pcall(H().play, self.f, H().SET1[what]) end
function S:set(k) return self.st.chamber20.sets[k or self.k] end

-- ---- input ----
function S:update(dt)
  dt = math.min(dt or 0, 0.1)
  self.t = self.t + dt
  if self.cer then self.cer:update(dt); return end
  if (self.mode == "holo" or self.mode == "cmd") and M.AMB_ON ~= false then pcall(self.ambient, self, dt) end
  if self.closing then
    self.fade = math.min(1, self.fade + dt / M.FADE)
    if self.fade >= 1 then self.closing = nil; local fn = self.after; self.after = nil; if fn then fn() end end
  else
    self.fade = math.max(0, self.fade - dt / M.FADE)
  end
  if self.toast then self.toast.t = self.toast.t - dt; if self.toast.t <= 0 then self.toast = nil end end
end
function S:go(fn) if self.closing then return end; self.closing, self.after = true, fn end

function S:items()
  return { { key = "edit", label = self:msg(M.TXT.edit, "EDIT") }, { key = "switch", label = self:msg(M.TXT.switch, "SWITCH") }, { key = "cancel", label = self:msg(M.TXT.cancel, "CANCEL") } }
end
function S:memberItems()
  local t = { { key = "move", label = self:msg(M.TXT.move, "MOVE") } }
  local set = self:set()
  if self.mm and self.mm.m == set.shadow and #set.normals > 1 then t[#t + 1] = { key = "rotate", label = self:msg(M.TXT.rotate, "ROTATE") } end -- xd36c2: the Shadow POKeMON turns to the next member (53522; Xd20Chamber.rotate)
  t[#t + 1] = { key = "summary", label = self:msg(M.TXT.summary, "SUMMARY") }
  t[#t + 1] = { key = "cancel", label = self:msg(M.TXT.cancel2, "CANCEL") }
  return t
end

-- the edit screen's cursor stops: the nodes, then PC/PARTY POKeMON, BACK
function S:stops()
  local set = self:set()
  local t = {}
  for _, n in ipairs(M.nodes(#set.normals, self.held ~= nil)) do t[#t + 1] = n end
  t[#t + 1] = { btn = "pc", x = 305, y = 428 }
  t[#t + 1] = { btn = "back", x = 558, y = 428 }
  return t
end
function S:memberAt(stop)
  local set = self:set()
  if not stop then return nil end
  if stop.mid then return set.shadow end
  if stop.ring then return set.normals[stop.ring] end
end

function S:ask(id, onYes, onNo)
  self.ques = { id = id, yes = true, onYes = onYes, onNo = onNo }
end

function S:switchSet(d)
  self.k = (self.k - 1 + d) % 9 + 1
  self.cur = math.min(self.cur, #self:stops())
  self:sfx("cursor")
end

function S:press(key)
  if self.cer then return true end
  if self.closing then return true end
  local A = (key == "return" or key == "space" or key == "z" or key == "kpenter")
  local B = (key == "escape" or key == "backspace" or key == "x")
  local Z = (key == "c" or key == "tab")
  local up, dn, lf, rt = key == "up" or key == "w", key == "down" or key == "s", key == "left" or key == "a", key == "right" or key == "d"
  local Lb, Rb = key == "q" or key == "pageup", key == "e" or key == "pagedown"
  if self.sum38 then local S38 = require("src.xd.Xd38Summary"); pcall(S38.overlayKey, self.sum38, key); if S38.overlayDone(self.sum38) then self.sum38 = nil end; return true end -- xd36c2 (xd38m)
  if self.toast then if A or B then self.toast = nil end; return true end
  if self.ques then -- YES / NO
    local q = self.ques
    if up or dn then q.yes = not q.yes; self:sfx("cursor")
    elseif A or B then
      local yes = q.yes and not B
      self.ques = nil
      self:sfx(B and "cancel" or "decide")
      if yes then if q.onYes then q.onYes() end elseif q.onNo then q.onNo() end
    end
    return true
  end
  if self.mode == "holo" then
    if Lb or lf then self:switchSet(-1)
    elseif Rb or rt then self:switchSet(1)
    elseif A then
      self:sfx("decide")
      if M.ready(self:set()) then self:ceremony()
      else self.mode, self.sel = "cmd", 1 end
    elseif B then
      self:sfx("cancel")
      self:ask(M.TXT.contView, nil, function() self:go(function() self:leave() end) end)
    end
  elseif self.mode == "cmd" then
    local items = self:items()
    if up then self.sel = (self.sel - 2) % #items + 1; self:sfx("cursor")
    elseif dn then self.sel = self.sel % #items + 1; self:sfx("cursor")
    elseif B then self.mode = "holo"; self:sfx("cancel")
    elseif A then
      local it = items[self.sel]
      self:sfx("decide")
      if it.key == "edit" then self:go(function() self.mode, self.cur = "edit", 1; M.stats.edit = M.stats.edit + 1 end)
      elseif it.key == "switch" then
        for d = 1, 8 do local s2 = self:set((self.k - 1 + d) % 9 + 1); if s2.shadow or #s2.normals > 0 then self.k = (self.k - 1 + d) % 9 + 1; break end end
        self.mode = "holo"
      else self.mode = "holo" end
    end
  elseif self.mode == "edit" then
    local stops = self:stops()
    if self.mm then -- the member's menu
      local items = self:memberItems()
      if up then self.mm.sel = (self.mm.sel - 2) % #items + 1; self:sfx("cursor")
      elseif dn then self.mm.sel = self.mm.sel % #items + 1; self:sfx("cursor")
      elseif B then self.mm = nil; self:sfx("cancel")
      elseif A then
        local it = items[self.mm.sel]
        local m = self.mm.m
        self.mm = nil
        self:sfx("decide")
        if it.key == "move" then self:take(m) elseif it.key == "rotate" then C().rotate(self.st, self.k)
        elseif it.key == "summary" then local okS, o = pcall(function() return require("src.xd.Xd38Summary").overlay(self.f, { m }, 1) end); if okS then self.sum38 = o end end -- xd36c2 (XD SUMMARY xd38m): the real summary screen
      end
      return true
    end
    if Lb then self:switchSet(-1)
    elseif Rb then self:switchSet(1)
    elseif up or lf then self.cur = (self.cur - 2) % #stops + 1; self:sfx("cursor")
    elseif dn or rt then self.cur = self.cur % #stops + 1; self:sfx("cursor")
    elseif Z then self:openPick()
    elseif A then
      local s = stops[self.cur]
      if s.btn == "pc" then self:openPick()
      elseif s.btn == "back" then self:sfx("decide"); self:ask(M.TXT.contEdit, nil, function() self:go(function() self.mode = "holo" end) end)
      elseif self.held then self:put(s)
      else
        local m = self:memberAt(s)
        if m then self.mm = { m = m, sel = 1 }; self:sfx("decide") end
      end
    elseif B then
      self:sfx("cancel")
      if self.held then self:unhold()
      else self:ask(M.TXT.contEdit, nil, function() self:go(function() self.mode = "holo" end) end) end
    end
  elseif self.mode == "pick" then
    self:pickKey(A, B, Z, up, dn, lf, rt)
  end
  return true
end

-- ---- holding / placing (the game's own way: pick a member up, put it on a spot; Xd20Chamber keeps the rule) ----
function S:take(m)
  local set = self:set()
  if set.shadow == m then set.shadow = nil
  else for i, n in ipairs(set.normals) do if n == m then table.remove(set.normals, i); break end end end
  self.held = { m = m, from = self.k }
  self.st.dirty = true
end
function S:unhold()
  local h = self.held
  if not h then return end
  self.held = nil
  local set = self:set(h.from)
  local C0 = C()
  if h.m.shadow and not h.m.purified then
    if not set.shadow then set.shadow = h.m else C0.toBox(self.st, h.m) end
  elseif #set.normals < C0.RING then set.normals[#set.normals + 1] = h.m
  else C0.toBox(self.st, h.m) end
  self.st.dirty = true
end
function S:put(stop)
  local h = self.held
  local set = self:set()
  local isSh = h.m.shadow and not h.m.purified
  if stop.mid and isSh then
    if set.shadow then local old = set.shadow; set.shadow = h.m; self.held = { m = old, from = self.k } else set.shadow = h.m; self.held = nil end
  elseif stop.ring and not isSh then
    local cur = set.normals[stop.ring]
    if cur then set.normals[stop.ring] = h.m; self.held = { m = cur, from = self.k }
    elseif #set.normals < C().RING then set.normals[#set.normals + 1] = h.m; self.held = nil end
  else self:sfx("cancel"); return end
  self:sfx("decide")
  M.stats.placed = M.stats.placed + 1
  C().stats.placed = C().stats.placed + 1
  self.st.dirty = true
end

-- ---- the PC picker (the PC box screen's windows; the box's members and, with Z, the party) ----
function S:openPick()
  self:sfx("decide")
  self:go(function() self.mode = "pick"; self.pk = { box = 1, cur = 1, party = false }; M.stats.pick = M.stats.pick + 1 end)
end
function S:pickList()
  local pk = self.pk
  if pk.party then return self.st.party or {}, 6 end
  self.st.boxes = self.st.boxes or {}
  self.st.boxes[pk.box] = self.st.boxes[pk.box] or { mons = {} }
  self.st.boxes[pk.box].mons = self.st.boxes[pk.box].mons or {}
  return self.st.boxes[pk.box].mons, 30
end
function S:pickKey(A, B, Z, up, dn, lf, rt)
  local pk = self.pk
  local list, n = self:pickList()
  local cols = pk.party and 1 or 6
  if Z then pk.party = not pk.party; pk.cur = 1; self:sfx("decide")
  elseif up then pk.cur = (pk.cur - 1 - cols) % n + 1; self:sfx("cursor")
  elseif dn then pk.cur = (pk.cur - 1 + cols) % n + 1; self:sfx("cursor")
  elseif lf then if pk.party then pk.cur = (pk.cur - 2) % n + 1 elseif pk.cur % 6 == 1 then pk.box = (pk.box - 2) % 8 + 1 else pk.cur = pk.cur - 1 end; self:sfx("cursor")
  elseif rt then if pk.party then pk.cur = pk.cur % n + 1 elseif pk.cur % 6 == 0 then pk.box = pk.box % 8 + 1 else pk.cur = pk.cur + 1 end; self:sfx("cursor")
  elseif B then self:sfx("cancel"); self:go(function() self.mode = "edit" end)
  elseif A then
    local m = list[pk.cur]
    if self.held and not m then -- put the held member back in the PC (the withdraw)
      if pk.party then if #self.st.party < 6 then self.st.party[#self.st.party + 1] = self.held.m; self.held = nil end
      else list[pk.cur] = self.held.m; self.held = nil end
      self:sfx("decide"); self.st.dirty = true
    elseif m and not self.held then -- pick a member up (the deposit starts)
      if pk.party then
        if #self.st.party <= 1 then self.toast = { text = self:msg(15331, "That's your last POKeMON!"), t = 2 }; return end
        table.remove(self.st.party, pk.cur)
      else list[pk.cur] = nil end
      self.held = { m = m, from = self.k }
      self:sfx("decide")
      self.st.dirty = true
      self:go(function() self.mode = "edit"; self.cur = 1 end)
    end
  end
end

-- ---- the ceremony ----
function S:ceremony()
  local set = self:set()
  if #set.normals == 0 then self.toast = { text = self:fill(M.TXT.ring, set.shadow and set.shadow.name), t = 3 }; return end
  local ok, cer = pcall(require("src.xd.Xd36Ceremony").new, self, set)
  if ok and cer then
    self.cer = cer
    M.stats.cer = M.stats.cer + 1
  else
    C().purify(self.st, self.k)
  end
end
function S:ceremonyDone()
  self.cer = nil
  local set = self:set()
  local m = set.shadow
  local inParty = #(self.st.party or {}) < 6
  C().purify(self.st, self.k)
  if m and not inParty then self.toast = { text = self:fill(M.TXT.toPc, m.name), t = 3 } end
  self:song(M.SONG)
  self.fade = 1
end

-- ---- drawing ----
local function tx(self, s, x, y, ox, oy, sc, col, align, w)
  local ui = self.ui
  if not ui then return end
  s = tostring(s or "")
  local k = sc or 0.9
  local xx = x
  if align and w then
    local tw = ui.g:textWidth(0, s) * k
    if align == "center" then xx = x + (w - tw) / 2 elseif align == "right" then xx = x + w - tw end
  end
  ui.g:text(0, s, ox + xx * self.s, oy + y * self.s, { scale = k * self.s, color = col or { 1, 1, 1, 1 } })
end

function S:drawStrip(ox, oy, s, a)
  local doc = self.doc
  if not doc then return end
  local P = require("src.xd.Xd27Pc")
  local strip = P.list(doc, M.WIN.strip) or {}
  local Wm = W()
  -- the digits (the chosen SET's in the box, the rest grey) and each used SET's two small bars
  local di = 0
  for _, e in ipairs(strip) do
    local p = e.part ~= 0 and doc.parts[e.part]
    if p and p.tex == 6106 then
      di = di + 1
      local on = di == self.k
      if not on then Wm.drawPart(self.f, doc, e.part, e.x, e.y, e.w, e.h, { 160, 160, 160, 150 * a }, ox, oy, s) end
      local set = self:set(di)
      if (set.shadow or #set.normals > 0) and not on then
        local bx = e.x - 13
        local fr = M.tempoFrac(C().tempo(set, self.ch.eff))
        love.graphics.setColor(0.15, 0.3, 0.9, a); love.graphics.rectangle("fill", ox + bx * s, oy + 103 * s, 45 * fr * s, 4 * s)
        local hc = M.heartCells(set.shadow)
        for c = 1, 5 do love.graphics.setColor(c <= hc and 0.6 or 0.3, c <= hc and 0.2 or 0.3, c <= hc and 0.9 or 0.3, a); love.graphics.rectangle("fill", ox + (bx + (c - 1) * 9) * s, oy + 112 * s, 8 * s, 4 * s) end
      end
    end
  end
  -- the SET box (0x71) over the chosen digit
  local box = P.list(doc, M.WIN.box) or {}
  local dx = (M.DIGIT_X[self.k] or 45) - 45
  for _, e in ipairs(box) do
    local p = e.part ~= 0 and doc.parts[e.part]
    if p and p.ttype == 0x12 and p.tex ~= 0 and p.tex ~= 6106 then Wm.drawPart(self.f, doc, e.part, e.x + dx, e.y, e.w, e.h, { 255, 255, 255, 255 * a }, ox, oy, s) end
  end
  local dig = strip[self.k]
  for _, e in ipairs(strip) do local p = e.part ~= 0 and doc.parts[e.part]; if p and p.tex == 6106 then if dig == nil then dig = e end end end
  local n = 0
  for _, e in ipairs(strip) do local p = e.part ~= 0 and doc.parts[e.part]; if p and p.tex == 6106 then n = n + 1; if n == self.k then dig = e end end end
  if dig then Wm.drawPart(self.f, doc, dig.part, dig.x, dig.y, dig.w, dig.h, { 255, 255, 255, 255 * a }, ox, oy, s) end
  local set = self:set()
  tx(self, self:msg(M.TXT.set, "SET"), 29 + dx, 49, ox, oy, 0.62, { 1, 1, 1, a }, "center", 56)
  tx(self, self:msg(M.TXT.tempo, "TEMPO"), 26 + dx, 99, ox, oy, 0.62, { 1, 1, 1, a }, "center", 60)
  tx(self, self:msg(M.TXT.purify, "PURIFY"), 24 + dx, 121, ox, oy, 0.62, { 1, 1, 1, a }, "center", 64)
  local fr = M.tempoFrac(C().tempo(set, self.ch.eff))
  love.graphics.setColor(0.12, 0.25, 0.85, a); love.graphics.rectangle("fill", ox + (33 + dx) * s, oy + 117 * s, 45 * fr * s, 4 * s)
  local hc = M.heartCells(set.shadow)
  for c = 1, 5 do love.graphics.setColor(c <= hc and 0.55 or 0.35, c <= hc and 0.15 or 0.35, c <= hc and 0.85 or 0.4, a); love.graphics.rectangle("fill", ox + (32 + dx + (c - 1) * 9.5) * s, oy + 139 * s, 8 * s, 5 * s) end
  love.graphics.setColor(1, 1, 1, 1)
end

-- the command / member window: window 0x35's nine-slice grown to n rows (RECONSTRUCTED place: Dolphin 415 .. 585 x 105 .. 214)
function S:drawRows(labels, sel, x, y, ox, oy, s, prompt)
  local doc = self.doc
  local Wm = W()
  local w, rowH = 170, 33
  local h = 18 + rowH * #labels
  local g = love.graphics
  local p = doc and doc.parts
  if p and p[100] and p[105] then
    local function part(id, px, py, pw, ph) Wm.drawPart(self.f, doc, id, px, py, pw, ph, { 255, 255, 255, 255 }, ox, oy, s) end
    part(105, x, y, 32, 12); part(105, x + w, y, -32, 12); part(102, x + 32, y, w - 64, 12)
    part(104, x, y + 12, 32, h - 24); part(104, x + w, y + 12, -32, h - 24); part(100, x + 32, y + 12, w - 64, h - 24)
    part(103, x, y + h - 12, 32, 12); part(103, x + w, y + h - 12, -32, 12); part(101, x + 32, y + h - 12, w - 64, 12)
  else
    H().frame(s, ox + x * s, oy + y * s, w * s, h * s, 10)
  end
  for i, l in ipairs(labels) do
    local ry = y + 9 + (i - 1) * rowH
    if i == sel then
      if not (Wm.drawCapsule and Wm.drawCapsule(self.f, doc, 189, x + 20, ry, w - 40, 255, true, self.t, ox, oy, s)) then
        g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.5 * s); g.rectangle("line", ox + (x + 20) * s, oy + ry * s, (w - 40) * s, 28 * s, 14 * s, 14 * s); g.setLineWidth(1)
      end
      pcall(require("src.xd.Xd10Menu").cursor, self.ui, ox + (x + 24) * s, oy + (ry + 5) * s, 18 * s)
    end
    tx(self, l, x + 52, ry + 4, ox, oy, 1.0, { 1, 1, 1, 1 })
  end
  self.rowRects = { x = x, y = y + 9, w = w, h = rowH, n = #labels }
  if prompt then self:talkBox(prompt, ox, oy, s) end
end

-- the chamber's message box: one line at the bottom left (Dolphin: 10 .. 384 x 424 .. 452 of 640 x 480)
M.TALK = { 10, 422, 374, 32 }
M.TALK_DY = 36 -- RECONSTRUCTED (Dolphin): the chamber's message box sits lower than the field's (window 0x52 at y 303)
function S:talkBox(text, ox, oy, s)
  local lines0 = {}
  for l in (tostring(text or "") .. "\n"):gmatch("(.-)\n") do if l ~= "" then lines0[#lines0 + 1] = l end end
  if self.ui then -- xd36c2: XD's own talk window 0x52 (Xd24Msg: the frame shape, the font, the arrow), two lines
    local okT, drawn = pcall(require("src.xd.Xd24Msg").drawTalk, self.ui, { pages = { lines0 }, page = 1, shown = 9999 }, ox, oy + M.TALK_DY * s, s, { arrow = true })
    if okT and drawn then return end
  end
  return self:talkBox1(text, ox, oy, s)
end
function S:talkBox1(text, ox, oy, s)
  local g = love.graphics
  local x, y, w, h = M.TALK[1], M.TALK[2], M.TALK[3], M.TALK[4]
  local lines = {}
  for l in (tostring(text or '') .. '\n'):gmatch('(.-)\n') do if l ~= '' then lines[#lines + 1] = l end end
  h = math.max(h, 10 + 22 * #lines)
  y = M.TALK[2] + M.TALK[4] - h
  g.setColor(0.55, 0.55, 0.58, 0.95); g.rectangle('fill', ox + x * s, oy + y * s, w * s, h * s, 6 * s, 6 * s)
  g.setColor(0.08, 0.08, 0.1, 0.95); g.rectangle('fill', ox + (x + 3) * s, oy + (y + 3) * s, (w - 6) * s, (h - 6) * s, 5 * s, 5 * s)
  for i, l in ipairs(lines) do tx(self, l, x + 14, y + 6 + (i - 1) * 22, ox, oy, 0.9, { 1, 1, 1, 1 }) end
  g.setColor(1, 1, 1, 1)
end
function S:drawQuestion(ox, oy, s)
  local q = self.ques
  if not q then return end
  self:talkBox(self:msg(q.id, ""), ox, oy, s)
  self.yn = self.yn or {}
  local okY = pcall(H().yesNo, self.ui, self.f, q.yes, ox, oy, s, self.yn)
  if not okY then self:drawRows({ "YES", "NO" }, q.yes and 1 or 2, 450, 192, ox, oy, s) end
end

-- the hologram's own sparkles: battle sequences wzx_relive_01 / _02 / _03 (events 0xF0 / 0xF3 / 0xEF: particle banks
-- x540 .. x542 - the notes and stars round the stage), looped at the stage's middle (RECONSTRUCTED: their caller is
-- not read; Dolphin shows the notes and stars all the time)
M.AMB = { "wzx_relive_01", "wzx_relive_02", "wzx_relive_03" }
function S:ambient(dt)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  if self.amb == nil then
    self.amb = {}
    local okD, D = pcall(SP.data, self.f)
    pcall(function() require("src.xd.Xd17Battle").install() end)
    for _, nm in ipairs(M.AMB) do
      local id = okD and D and D.names and D.names[nm]
      if id then self.amb[#self.amb + 1] = { id = id } end
    end
  end
  for _, e in ipairs(self.amb) do
    if not e.s or not e.alive then
      e.app = { f = self.f, t = 0 }
      e.a = { x = 0, y = 5, z = 0, facing = 0 }
      local ok, s = pcall(SP.new, e.app, e.id, e.a)
      e.s, e.t, e.alive = ok and s or nil, 0, ok and s ~= nil
    end
    if e.s and e.alive then
      e.t = e.t + dt; e.app.t = e.t
      local ok, al = pcall(SP.update, e.app, e.s)
      e.alive = ok and al and e.t < 20 or false
    end
  end
end
function S:drawAmbient(vp, ox, oy, w, h, L)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  for _, e in ipairs(self.amb or {}) do
    if e.s and e.alive then
      e.app.project = function(_, _, _, px, py, pz)
        local cx = vp[1] * px + vp[2] * py + vp[3] * pz + vp[4]
        local cy = vp[5] * px + vp[6] * py + vp[7] * pz + vp[8]
        local cw = vp[13] * px + vp[14] * py + vp[15] * pz + vp[16]
        if cw <= 0.001 then return nil end
        return ox + (cx / cw * 0.5 + 0.5) * w, oy + (0.5 - cy / cw * 0.5) * h
      end
      love.graphics.push("all")
      pcall(SP.draw, e.app, e.s, L, { s = 1, ox = 0, oy = 0 })
      love.graphics.pop()
    end
  end
end

function S:drawHolo(L, ox, oy, s, a)
  local w, h = math.max(32, math.floor(640 * s)), math.max(32, math.floor(480 * s))
  local cv, vp = M.renderHolo(self.f, w, h, { set = self:set(), time = self.t, frame = self.t * 30, camFrame = 0 })
  love.graphics.setColor(1, 1, 1, a)
  love.graphics.draw(cv, ox, oy)
  if vp and M.AMB_ON ~= false then self:drawAmbient(vp, ox, oy, w, h, L) end
end

function S:drawEdit(L, ox, oy, s, a)
  local g = love.graphics
  local f, doc = self.f, self.doc
  local w, h = math.max(32, math.floor(640 * s)), math.max(32, math.floor(480 * s))
  local bg = M.renderCsr(f, w, h)
  g.setColor(1, 1, 1, a); g.draw(bg, ox, oy)
  if not doc then return end
  local P = require("src.xd.Xd27Pc")
  local list = P.list(doc, M.WIN.edit) or {}
  P.static(f, doc, list, ox, oy, s, { [305] = true, [306] = true, [307] = true, [309] = true }, 255 * a)
  local set = self:set()
  local C0 = C()
  -- the TEMPO wedge (parts 305 / 306 cut to the TEMPO) and the words
  local fr = M.tempoFrac(C0.tempo(set, self.ch.eff))
  for _, e in ipairs(list) do
    if (e.part == 305 or e.part == 306) and fr > 0 then
      g.setScissor(ox + e.x * s, oy + e.y * s, math.max(1, e.w * fr * s), e.h * s)
      W().drawPart(f, doc, e.part, e.x, e.y, e.w, e.h, { 40, 60, 255, 255 * a }, ox, oy, s)
      g.setScissor()
    end
  end
  tx(self, self:msg(M.TXT.arrange, "SET ARRANGEMENT"), 28, 163, ox, oy, 0.95, { 1, 1, 1, a }, "center", 190)
  tx(self, (self:msg(M.TXT.setN, "SET"):gsub("%s*$", "")) .. " " .. self.k, 44, 241, ox, oy, 0.95, { 1, 1, 1, a })
  tx(self, self:msg(M.TXT.tempo, "TEMPO"), 44, 264, ox, oy, 0.72, { 1, 1, 1, a })
  tx(self, self:msg(M.TXT.pc, "PC/PARTY POKeMON"), 206, 419, ox, oy, 0.95, { 1, 1, 1, a }, "center", 247)
  tx(self, self:msg(M.TXT.back, "BACK"), 531, 419, ox, oy, 0.95, { 1, 1, 1, a }, "center", 57)
  -- the Shadow POKeMON's panel: name, Lv, heart cells, types, FLOW
  local sh = set.shadow
  if sh then
    tx(self, sh.name or "?", 461, 236, ox, oy, 0.72, { 1, 1, 1, a })
    tx(self, self:msg(M.TXT.lv, "Lv"):gsub("%s*$", ""), 554, 236, ox, oy, 0.72, { 1, 1, 1, a })
    tx(self, tostring(sh.level or ""), 578, 236, ox, oy, 0.72, { 1, 1, 1, a })
    local hc = M.heartCells(sh)
    for c = 1, 5 do g.setColor(c <= hc and 0.55 or 0.25, c <= hc and 0.12 or 0.25, c <= hc and 0.8 or 0.3, a); g.rectangle("fill", ox + (465 + (c - 1) * 26) * s, oy + 256 * s, 24 * s, 11 * s) end
    local types = C0.typesOf and C0.typesOf(sh)
    if types and self.ui then for i = 1, 2 do local t = types[i]; if t ~= nil and not (i == 2 and t == types[1]) then pcall(require("src.xd.Xd11Summary").typeTag, self.ui, t, ox + (493 + (i - 1) * 0 - (types[2] and types[2] ~= types[1] and 37 or 0) + (i - 1) * 74) * s, oy + 273 * s, 70 * s, 18 * s) end end end
  end
  tx(self, self:msg(M.TXT.flow, "FLOW"), 493, 293, ox, oy, 0.72, { 1, 1, 1, a })
  local flows = sh and C0.typesOf and C0.flows(set, self.ch.eff, C0.typesOf)
  for _, e in ipairs(list) do
    if e.part == 307 or e.part == 309 then
      local lit = flows or (e.part == 307 and fr > 0 and (e.x - 462) / 110 < fr)
      W().drawPart(f, doc, e.part, e.x, e.y, e.w, e.h, lit and { 60, 120, 255, 255 * a } or { 60, 60, 70, 255 * a }, ox, oy, s)
    end
  end
  -- the nodes, the links, the faces
  local nodes = M.nodes(#set.normals, self.held ~= nil)
  local function X(v) return ox + v * s end
  local function Y(v) return oy + v * s end
  g.setColor(0.75, 0.95, 1, 0.9 * a); g.setLineWidth(2 * s); g.circle("line", X(M.NODE_C[1]), Y(M.NODE_C[2]), M.NODE_R * s); g.setLineWidth(1)
  local ring = {}
  for _, n in ipairs(nodes) do if n.ring then ring[#ring + 1] = n end end
  local eff = self.ch.eff
  for i, n in ipairs(ring) do
    local m1, m2 = set.normals[i], set.normals[i % #ring + 1]
    if m1 and m2 and #ring > 1 then
      local lvl = C0.level(eff(m1, m2))
      g.setColor(lvl == 2 and 0.5 or 0.85, lvl == 2 and 0.85 or 0.9, 1, a); g.setLineWidth((1 + lvl * 1.5) * s)
      local n2 = ring[i % #ring + 1]
      if #ring == 2 then g.line(X(n.x), Y(n.y), X(n2.x), Y(n2.y)) else g.line(X(n.x), Y(n.y), X(n2.x), Y(n2.y)) end
      g.setLineWidth(1)
    end
  end
  if sh and #set.normals > 0 then
    local fi = math.min(set.face or 1, #set.normals)
    local fn = ring[fi]
    if fn then local lvl = C0.level(eff(sh, set.normals[fi])); g.setColor(0.7, 0.85, 1, a); g.setLineWidth((1.5 + lvl) * s); g.line(X(M.NODE_C[1]), Y(M.NODE_C[2]), X(fn.x), Y(fn.y)); g.setLineWidth(1) end
  end
  local faceOf = function(m, cx, cy, r, tint)
    -- xd36c2: the game's SET ARRANGEMENT shows each member as its small 3D model (Dolphin: EEVEE / TEDDIURSA whole, posed),
    -- not the battle face: the summary viewer's live model (Xd11Summary.drawModel) at the node's size
    self.iconBags = self.iconBags or {}
    local bag = self.iconBags[m.species] or { f = f }
    self.iconBags[m.species] = bag
    local okM, drawn = pcall(M.icon, f, m, cx, cy, r * 1.25, self.t)
    if okM and drawn then if tint then g.setColor(tint[1], tint[2], tint[3], 0.35 * a); g.setBlendMode("add"); g.circle("fill", cx, cy, r); g.setBlendMode("alpha") end; return end
    local okF, img = pcall(require("src.xd.XdBattleHud").face, { f = f, _faces8 = self.faces or {} }, m.species, m)
    self.faces = self.faces or {}
    if not (okF and img) then return end
    local iw = math.min(img:getWidth(), img:getHeight())
    if img:getWidth() == img:getHeight() and iw >= 84 then iw = iw / 2 end
    if tint then g.setColor(tint[1], tint[2], tint[3], a) else g.setColor(1, 1, 1, a) end
    g.draw(img, g.newQuad(0, 0, iw, iw, img:getWidth(), img:getHeight()), cx - r, cy - r, 0, 2 * r / iw, 2 * r / iw)
  end
  for _, n in ipairs(nodes) do
    local m = n.mid and sh or (n.ring and set.normals[n.ring])
    W().drawPart(f, doc, 660, n.x - 37, n.y - 37, 74, 74, { 255, 255, 255, 255 * a }, ox, oy, s)
    if m then
      faceOf(m, X(n.x), Y(n.y), 22 * s, (m.shadow and not m.purified) and { 0.65, 0.35, 1 } or nil)
      if n.ring and self.ui then
        local t = C0.typesOf and C0.typesOf(m)
        if t then pcall(require("src.xd.Xd11Summary").typeTag, self.ui, t[1], X(n.x + 42), Y(n.y - 22), 70 * s, 18 * s) end
      end
    elseif n.ring then tx(self, "?", n.x - 6, n.y - 12, ox, oy, 1.1, { 1, 1, 1, a }) end
  end
  -- the cursor (the catch cursor's ring + its arrow, parts 533 / 532) and the held member
  local stp = self:stops()[self.cur]
  if stp and not self.ques then
    local cx, cy = stp.x, stp.y
    if stp.btn then cx = stp.btn == "pc" and 186 or 517; cy = 428 end
    W().drawPart(f, doc, 533, cx - 37, cy - 37, 74, 74, { 255, 255, 255, 255 * a }, ox, oy, s)
    W().drawPart(f, doc, 532, cx - 42, cy - 10, 20, 20, { 255, 255, 255, 255 * a }, ox, oy, s)
    if self.held then faceOf(self.held.m, X(cx + 14), Y(cy - 24), 16 * s) end
  end
  if self.mm then local mi = {}; for _, it in ipairs(self:memberItems()) do mi[#mi + 1] = it.label end; self:drawRows(mi, self.mm.sel, 415, 105, ox, oy, s, self:fill(M.TXT.what, self.mm.m.name)) end
end

function S:drawPick(L, ox, oy, s, a)
  local P = require("src.xd.Xd27Pc")
  local f = self.f
  local g = love.graphics
  g.setColor(0.05, 0.02, 0.03, a); g.rectangle("fill", ox, oy, 640 * s, 480 * s)
  local ui = self.ui
  local pk = self.pk
  local face = function(m, cx, cy, r)
    local okF, img = pcall(require("src.xd.XdBattleHud").face, { f = f, _faces8 = self.faces or {} }, m.species, m)
    if not (okF and img) then return end
    local iw = math.min(img:getWidth(), img:getHeight())
    if img:getWidth() == img:getHeight() and iw >= 84 then iw = iw / 2 end
    g.setColor(1, 1, 1, 1)
    g.draw(img, g.newQuad(0, 0, iw, iw, img:getWidth(), img:getHeight()), cx - r, cy - r, 0, 2 * r / iw, 2 * r / iw)
  end
  pcall(P.main, f, ox, oy, s)
  local list = self:pickList()
  if pk.party then pcall(P.party, ui, f, ox, oy, s, { party = self.st.party, cur = pk.cur, face = face, label = H().label(f, 15330, "Party POKeMON") })
  else pcall(P.box, ui, f, ox, oy, s, { box = pk.box, name = ("BOX %d"):format(pk.box), mons = list, cur = pk.cur, face = face, heldFace = self.held and self.held.m }) end
  tx(self, (self:msg(M.TXT.setN, "SET"):gsub("%s*$", "")) .. " " .. self.k, 520, 421, ox, oy, 0.85, { 1, 1, 1, a }, "center", 80)
end

function S:draw(L)
  local g = love.graphics
  local ox, oy, s = H().view(L)
  self.s = s
  g.setColor(0, 0, 0, 1); g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  if self.cer then self.cer:draw(L, ox, oy, s); return end
  local a = 1
  if self.mode == "holo" or self.mode == "cmd" then
    self:drawHolo(L, ox, oy, s, a)
    self:drawStrip(ox, oy, s, a)
    if self.mode == "cmd" then local it = self:items(); self:drawRows({ it[1].label, it[2].label, it[3].label }, self.sel, 415, 105, ox, oy, s) end
  elseif self.mode == "edit" then
    self:drawEdit(L, ox, oy, s, a)
    self:drawStrip(ox, oy, s, a)
  elseif self.mode == "pick" then
    self:drawPick(L, ox, oy, s, a)
  end
  self:drawQuestion(ox, oy, s)
  if self.toast then self:talkBox(self.toast.text, ox, oy, s) end
  if self.fade > 0 then g.setColor(0, 0, 0, self.fade); g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h) end
  if self.sum38 then local S38 = require("src.xd.Xd38Summary"); pcall(S38.overlayDraw, self.sum38, L); if S38.overlayDone(self.sum38) then self.sum38 = nil end end -- xd36c2 (xd38m)
  g.setColor(1, 1, 1, 1)
end

function S:touch(x, y)
  local L = self.lastL
  if not L then return self:press("return") end
  local ox, oy, s = H().view(L)
  local gx, gy = (x - ox) / s, (y - oy) / s
  if self.ques then return self:press(gy < 240 and "up" or "return") end
  if self.mode == "holo" then
    for k, dx in ipairs(M.DIGIT_X) do if gy < 120 and math.abs(gx - (dx + 11)) < 30 then if k == self.k then return self:press("return") end; self.k = k; return true end end
    return self:press("return")
  elseif self.mode == "cmd" or (self.mode == "edit" and self.mm) then
    local r = self.rowRects
    if r and gx >= r.x and gx <= r.x + r.w and gy >= r.y and gy <= r.y + r.h * r.n then
      local i = math.floor((gy - r.y) / r.h) + 1
      local cur = self.mode == "cmd" and self.sel or self.mm.sel
      if i == cur then return self:press("return") end
      if self.mode == "cmd" then self.sel = i else self.mm.sel = i end
      return true
    end
    return self:press("escape")
  elseif self.mode == "edit" then
    for i, st in ipairs(self:stops()) do
      local cx, cy = st.x, st.y
      if st.btn then cx = st.btn == "pc" and 305 or 558 end
      if math.abs(gx - cx) < (st.btn and 120 or 40) and math.abs(gy - cy) < 30 then
        if self.cur == i then return self:press("return") end
        self.cur = i; return true
      end
    end
    if gy < 130 then return self:press(gx < 320 and "q" or "e") end
  elseif self.mode == "pick" then
    if gy > 400 and gx < 260 then return self:press("c") end
    if gy > 400 and gx > 480 then return self:press("escape") end
    return self:press("return")
  end
  return true
end

return M
