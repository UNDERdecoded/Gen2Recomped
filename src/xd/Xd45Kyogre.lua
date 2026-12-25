-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 45 XD-STORY (-- xd45s): THE ROBO KYOGRE CROSSING (USER 2026-12-24: "Does the Robo Kyogre ride
-- cutscene play?" - it did not: 38.63 jumped straight to the far side). Installed by Xd24Story (nat 38.63).
-- FROM CODE (start.dol, kit xd/xd29s NOTES_r35 "Round 45"):
--   38.63 (k) = 0x801C17D4 -> 0x800A6D2C: k kept at r13 - 0x53B4, then the special floor 0x3A9 (0x80126320). The
--   floor's functions: init 0x800A6CF0 (object 0x800A6450 -> 0x800A66D0), update 0x800A6CCC (-> 0x800A6570),
--   exit 0x800A6C94 (sound 0x5B8 stopped, 0x8018509C; the files released).
--   0x800A66D0 (the archive mechkyogre_movedemo, group 0xA18):
--     * the song: 0x801834B4 (1000) = the current song faded over 1000 ms; k = 0 only: 0x80183744 (0x53D, 0, 0x7F)
--       = song 0x53D; sound 0x5B8 started (0x80185154: volume 0x7F) - the engine, stopped by the exit.
--     * the PATH: file 0x2121 null_umi_r1 (k = 0) / 0x2120 null_umi_l1 (k = 1): a two-joint null whose clip 0
--       (0x8009E548 (.., 0, r13 - 0x7D48 = 1 loop, start r2 - 0x7348 = 0.0)) moves joint 1; its END frame is
--       kept (0x8009E450 -> +0x24).
--     * 0x1B87 mckyogre_1100 rides the null's joint 1 and 0x21AC kyowake_0100 (the wake) rides mckyogre's
--       joint 1: 0x8009E27C (child, parent, joint) -> 0x800FC918 (parent, joint) -> 0x800F8110 (child, joint,
--       7 = the whole transform). Both play clip 8 looped from 0.0 (0x8009E548 (.., 8, 1, 0.0)).
--     * particles on mckyogre's joints 5 / 0x13 / 0x1A / 0xC (0x8009E320): k = 1 mckyogre_ptl / _ptl_02,
--       k = 0 mckyogre_teil01 / teil02, both _ptl_arm / _ptl_arm_02 - NOT PORTED (the banks are not in the
--       cache: kit-only import for a later bump).
--     * the CAMERA: 0x211F cam_umi_r1 (k = 0) / 0x211E cam_umi_l1 (k = 1) through 0x801971C8 (33.27's player:
--       field/FieldEventCam's 0.5 frame a tick); far 50000 (0x800EC7F4, r2 - 0x7344).
--   0x800A6570 (update, blocking): while the null's frame < END - 40.0 (r13 - 0x7D3C = 40.0: the fade starts at
--     frame 110 of 150; Dolphin ky0 / ky1: the fade begins 115 / 112 dumped frames after the first shown one) a frame is waited
--     (0x801034E8); no button is read (NO SKIP). Then fade 3 (to black) over 0.7 s (r13 - 0x7D38, 0x801A7854)
--     and wait for it (0x801A770C), then 0x800A6648 picks the floor: k = 1 -> common_rel value table +0x118
--     (= 0x99 M6_out) entry 10; k = 0 -> value +0x1D8 (= game value 0x3EE) < 2: set it to 2, floor 0x56
--     (D6_out_all) entry 0; else +0x1F0 (= 0x58 D6_out_foot) entry 0 (0x801202E0), and the arrival function
--     0x8011E954 (0, 0x05960008 = the common fade_in).
--   The table at r13 - 0x7644 is common_rel's (offset 0xA79A8 in the disc's common_rel: +0x118 / +0x1D8 / +0x1F0
--   read by the kit probe; the game values 0x3E1 at +0x94 next to it agree).
-- RECONSTRUCTED / FITTED (labelled): the null's clip as decoded by the kit probe from the disc's null_umi DATs
-- (one u16 / 32 linear Z key pair over 150 frames on joint 1, joint 1's rest rotation Y) is kept here as
-- M.PATHS until a cache import carries it (M.decodeNull reads the same from the DAT bytes; Xd45Import-ready);
-- the clip rate = the field's 0.5 a tick (30 frames a second, as FieldEventCam); the scene cuts in (the floor's
-- init shows no fade); the near plane 1.0 (the camera DAT's 0.1 costs depth precision).
-- No game data here beyond those few labelled numbers.

local M = { ON = true }
M.FLOOR = 0x3A9
M.ARCHIVE = "mechkyogre_movedemo"
M.KYOGRE, M.WAKE = "mckyogre_1100", "kyowake_0100"
M.CLIP = 8                 -- 0-based (0x8009E548 r5)
M.RIDE_JOINT = 1           -- the null's joint mckyogre rides; mckyogre's joint the wake rides (0x8009E27C r6)
M.END_MARGIN = 40.0        -- r13 - 0x7D3C (start.dol .sdata: 40.0)
M.FADE_OUT = 0.7           -- r13 - 0x7D38 (fade kind 3)
M.RATE = 0.5               -- frames a 60 Hz tick (FieldEventCam.RATE)
M.FAR = 50000              -- r2 - 0x7344
M.NEAR = 1.0               -- FITTED (precision)
M.SONG_FADE = 1.0          -- 0x801834B4 (1000)
M.SONG_K0 = 0x53D          -- 0x80183744 (0x53D, 0, 0x7F), k = 0 only
M.ENGINE = 0x5B8           -- 0x80185154 / 0x8018509C
M.CAMS = { [0] = 0x211F, [1] = 0x211E }   -- cam_umi_r1 / cam_umi_l1
M.FIRST_VALUE = 0x3EE      -- common_rel table +0x1D8
M.FLYOVER_FLAG = 1697      -- D6_out_all hero_main: its fly-over runs while this is 0 (0.131 (1697, 1), then 38.22 (88, 0))
M.DEST = {                 -- 0x800A6648
  [1] = { floor = 0x99, entry = 10 },
  first = { floor = 0x56, entry = 0 },
  [0] = { floor = 0x58, entry = 0 },
}
-- the nulls' clip 0 (RECONSTRUCTED from the disc's null_umi_r1 / null_umi_l1 by the kit probe; see M.decodeNull):
-- joint 1 at x 0 y 0, its rest rotation Y, Z linear z0 -> z1 over `frames`
M.PATHS = {
  [0] = { rotY = math.pi, z0 = 34999 / 16, z1 = 15799 / 16, frames = 150 },   -- null_umi_r1: Gateon -> Citadark (u16 frac 4)
  [1] = { rotY = 0, z0 = 23903 / 32, z1 = 62342 / 32, frames = 150 },         -- null_umi_l1: Citadark -> Gateon (u16 frac 5)
  -- (both checked against M.decodeNull on the disc's DATs by the kit probe, xd29s NOTES "Round 45")
}
M.stats = { begun = 0, ended = 0, missing = 0, first = 0, frames = 0 }

local function log(s, msg)
  M.stats.last = msg
  if s and s.log then pcall(s.log, s, "xd45s kyogre: " .. msg) end
end

-- (pure) where 0x800A6648 sends the crossing: floor, entry, setFirst (value 0x3EE := 2)
function M.dest(k, firstVal)
  if k == 1 then return M.DEST[1].floor, M.DEST[1].entry, false end
  if (firstVal or 0) < 2 then return M.DEST.first.floor, M.DEST.first.entry, true end
  return M.DEST[0].floor, M.DEST[0].entry, false
end

-- (pure) the null joint's position / facing (degrees) at clip frame t
function M.pathAt(path, t)
  local u = math.max(0, math.min(1, t / math.max(1, path.frames)))
  return 0, 0, path.z0 + (path.z1 - path.z0) * u, math.deg(path.rotY or 0)
end

-- (pure) the scene is over: the null's frame passed END - 40.0 (0x800A6570's test)
function M.done(path, t) return t > (path.frames - M.END_MARGIN) end

-- (pure) a HAL DAT null like null_umi_*: { rotY, z0, z1, frames } from its bytes (the first JObj's child's rest
-- rotation Y and the first FObj track of type 7 (translation Z) with linear u16/s16/float keys), or nil, why.
-- Meant for a cache import (no disc data is read at play time).
function M.decodeNull(raw)
  if type(raw) ~= "string" or #raw < 0x40 then return nil, "short" end
  local function u32(o) local a, b, c, d = raw:byte(o + 1, o + 4); return ((a * 256 + b) * 256 + c) * 256 + d end
  local function f32(o)
    local x = u32(o); if x == 0 then return 0 end
    local sign = x >= 0x80000000 and -1 or 1
    local e, m = math.floor(x / 0x800000) % 256, x % 0x800000
    return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
  end
  local B = 0x20
  local dsz = u32(4)
  if B + dsz > #raw then return nil, "bad header" end
  local child = u32(B + 0x08)
  if child == 0 or child + 0x40 > dsz then return nil, "no child joint" end
  local rotY = f32(B + child + 0x18)
  -- the FObj: { next, length, start f32, u8 type, u8 value format, u8 slope format, pad, data* }
  for o = 0, dsz - 0x14, 4 do
    local len, ty, vf = u32(B + o + 4), raw:byte(B + o + 0x0C + 1), raw:byte(B + o + 0x0D + 1)
    if ty == 7 and len > 0 and len <= 64 and u32(B + o + 8) == 0 then
      local d = u32(B + o + 0x10)
      if d + len <= dsz then
        local p = B + d
        local op = raw:byte(p + 1); p = p + 1
        local kind, n = op % 16, math.floor(op / 16) + 1
        local fmt, frac = math.floor(vf / 32), vf % 32
        local function val()
          if fmt == 0 then local v = f32(p); p = p + 4; return v end
          local a, b = raw:byte(p + 1, p + 2); p = p + 2
          local v = a + b * 256
          if fmt == 1 and v >= 0x8000 then v = v - 0x10000 end
          return v / 2 ^ frac
        end
        local function delta() local v, sh = 0, 0; repeat local c = raw:byte(p + 1); p = p + 1; v = v + (c % 128) * 2 ^ sh; sh = sh + 7 until c < 128; return v end
        if kind == 2 and n >= 2 and (fmt == 0 or fmt == 1 or fmt == 2) then
          local z0 = val(); local fr = delta(); local z1 = val()
          return { rotY = rotY, z0 = z0, z1 = z1, frames = fr }
        end
      end
    end
  end
  return nil, "no Z track"
end

-- import side (for the next cache bump; NOT wired - the bump's owner adds the call): the archive's two nulls ->
-- { [0] = path, [1] = path } for M.CACHE_PATH (`return { paths = ... }`). fs = a parsed Fsys of mechkyogre_movedemo.fsys.
M.CACHE_PATH = "data/generated/xd_r45.lua"
M.NULLS = { [0] = "null_umi_r1", [1] = "null_umi_l1" }
function M.collect(fs)
  local out = {}
  for k, nm in pairs(M.NULLS) do
    local okR, raw = pcall(fs.read, fs, nm)
    local d = okR and raw and M.decodeNull(raw)
    if d then out[k] = d end
  end
  return out
end

-- play side: the cache's paths when a cache carries them, else M.PATHS
local function cachedPaths(f)
  if f.xd45paths == nil then
    local ok, v = pcall(function() return f.cache:loadLua(M.CACHE_PATH) end)
    f.xd45paths = ok and type(v) == "table" and type(v.paths) == "table" and v.paths or false
  end
  return f.xd45paths or nil
end

-- ---- the scene ------------------------------------------------------------------------------
local function findRoom(f)
  for _, rec in ipairs(f.index and f.index.rooms or {}) do
    if rec.archive == M.ARCHIVE and rec.file then return rec end
  end
end

local function modelRec(f, name)
  for _, rec in ipairs(f.index and f.index.models or {}) do
    if rec.name == name and rec.archive == M.ARCHIVE and rec.anim then return rec end
  end
  return f.modelRec and f:modelRec(name, M.ARCHIVE) or nil
end

local function camera(f, id)
  local EvCam = require("src.colosseum.field.FieldEventCam")
  local cams = EvCam.cameras(f)
  return cams and cams[id]
end

-- the scene's objects; nil, why when the cache lacks a part
function M.build(f, k)
  local Actor = require("src.colosseum.field.FieldActor")
  local CmdlMesh = require("src.colosseum.render.CmdlMesh")
  local rr = findRoom(f)
  local kr, wr = modelRec(f, M.KYOGRE), modelRec(f, M.WAKE)
  local cam = camera(f, M.CAMS[k] or M.CAMS[0])
  local cp = cachedPaths(f)
  local path = (cp and cp[k]) or M.PATHS[k] or M.PATHS[0]
  if not (rr and kr and cam) then return nil, ("room %s kyogre %s camera %s"):format(tostring(rr ~= nil), tostring(kr ~= nil), tostring(cam ~= nil)) end
  local e = { k = k, t = 0, path = path, cam = cam, phase = "ride", roomRec = rr }
  e.room = CmdlMesh.load(f.cache, rr.file, f.texCache)
  e.props = {}
  for _, pr in ipairs(rr.props or {}) do
    if pr.file and pr.anim then
      local m = Actor.model(f, pr)
      if m.mesh and m.mesh.skin and m.anims then
        local a = Actor.new(m, nil, 0, 0, 0, 0)
        a.clipIx = 1; a.clip = Actor.clip(m, 1) or false; a.frame = 0; a.role = "prop"
        a.sky47 = M.isSky47(pr) -- xd47s
        e.props[#e.props + 1] = a
      end
    end
  end
  local function actor(rec)
    local m = Actor.model(f, rec)
    local a = Actor.new(m, nil, 0, 0, 0, 0)
    a.role = "scene"; a.clipIx = M.CLIP + 1; a.clip = Actor.clip(m, M.CLIP + 1) or false; a.frame = 0
    return a
  end
  e.kyogre = actor(kr)
  if wr then e.wake = actor(wr) end
  return e
end

-- the riders: mckyogre on the null's joint 1, the wake on mckyogre's joint 1 (the whole transform)
function M.place(e)
  local x, y, z, facing = M.pathAt(e.path, e.t)
  local ky = e.kyogre
  ky.x, ky.y, ky.z, ky.facing = x, y, z, facing
  local w = e.wake
  if not w then return end
  local sk = ky.m and ky.m.mesh and ky.m.mesh.skin and ky.m.mesh.skin.skeleton
  local jm
  if sk and M.RIDE_JOINT < sk.n then pcall(sk.pose, sk, ky.clip, ky.frame or 0); jm = sk.world[M.RIDE_JOINT + 1] end
  local r = math.rad(facing)
  local c, s = math.cos(r), math.sin(r)
  if jm then
    -- world = Ry(facing) * joint (row-major 3x4)
    local R = { c, 0, s, 0, 1, 0, -s, 0, c }
    local rot = {}
    for i = 0, 2 do
      for j = 0, 2 do
        rot[i * 3 + j + 1] = R[i * 3 + 1] * jm[j + 1] + R[i * 3 + 2] * jm[4 + j + 1] + R[i * 3 + 3] * jm[8 + j + 1]
      end
    end
    w.rot39 = rot
    w.x = x + c * jm[4] + s * jm[12]
    w.y = y + jm[8]
    w.z = z - s * jm[4] + c * jm[12]
  else
    w.rot39 = nil
    w.x, w.y, w.z, w.facing = x, y, z, facing
  end
end

function M.begin(s, k)
  local f = s and s.f
  if not f then return false end
  local ok, e, why = pcall(M.build, f, k)
  if not ok then why = e; e = nil end
  if not e then
    M.stats.missing = M.stats.missing + 1
    log(s, "the scene is not in the cache (" .. tostring(why) .. "): the floor change only")
    return false
  end
  M.stats.begun = M.stats.begun + 1
  f.kyo45 = e
  s.kyo45 = e
  M.hook(f)
  M.place(e)
  local cut = s.cut
  if cut then cut.fadeA, cut.fadeTo, cut.fadeRate = 0, 0, 0 end -- the floor's init draws no fade: the scene cuts in
  pcall(function() require("src.xd.XdMusic").fadeOut(M.SONG_FADE) end)
  if k == 0 then pcall(function() require("src.xd.XdMusic").play(f.cache, M.SONG_K0) end) end
  pcall(function() require("src.xd.Xd19Audio").play(f.cache, M.ENGINE) end)
  log(s, ("k %d: path z %.1f -> %.1f over %d frames, camera %d frames"):format(k, e.path.z0, e.path.z1, e.path.frames, e.cam.frames or 0))
  return true
end

local function finish(s, e)
  local f = s.f
  f.kyo45, s.kyo45 = nil, nil
  pcall(function() require("src.xd.Xd19Audio").stop(M.ENGINE) end) -- the floor's exit (0x800A6C94)
  M.stats.ended = M.stats.ended + 1
  local St = require("src.xd.XdState")
  local firstVal = s.state and St.val(s.state, M.FIRST_VALUE) or 0
  -- RECONSTRUCTED (old port saves): D6_out_all's hero_main plays its fly-over only while flag 1697 is 0 (then sets
  -- it and goes to floor 0x58); a save that crossed before xd45s has 1697 set but value 0x3EE unset and would wait
  -- in D6_out_all for ever - treat it as crossed (the game sets both on the same first crossing)
  if firstVal < 2 and s.state and St.val(s.state, M.FLYOVER_FLAG) ~= 0 then firstVal = 2 end
  local floor, entry, setFirst = M.dest(e.k, firstVal)
  if setFirst and s.state then St.setVal(s.state, M.FIRST_VALUE, 2); M.stats.first = M.stats.first + 1 end
  log(s, ("k %d done: floor 0x%X entry %d%s"):format(e.k, floor, entry, setFirst and " (value 0x3EE := 2)" or ""))
  local i = s.roomOfRid and s:roomOfRid(floor)
  if not i and floor == M.DEST.first.floor then floor, entry = M.DEST[0].floor, M.DEST[0].entry end -- no D6_out_all in the cache
  s.floorAsked = true
  s.stats.floors = (s.stats.floors or 0) + 1
  pcall(s.floorChange, s, floor, entry)
  local cut = s.cut
  if cut then cut.fadeTo, cut.fadeRate = 0, 1 / 0.5 end -- the arrival's common fade_in (0x05960008)
end

function M.update(s, dt)
  local e = s and s.kyo45
  if not e then return end
  dt = math.min(dt or 0, 0.1)
  local cut = s.cut
  if e.phase == "ride" then
    e.t = e.t + dt * 60 * M.RATE
    M.stats.frames = M.stats.frames + 1
    if M.done(e.path, e.t) then
      e.phase = "fade"
      if cut then cut.fadeWhite = false; cut.fadeTo = 1; cut.fadeRate = 1 / M.FADE_OUT end
      e.fadeT = 0
    end
  elseif e.phase == "fade" then
    e.fadeT = e.fadeT + dt
    if (not cut) or cut.fadeA >= 1 or e.fadeT > M.FADE_OUT + 0.5 then return finish(s, e) end
  end
  e.kyogre:update(dt)
  if e.wake then e.wake:update(dt) end
  for _, a in ipairs(e.props) do a:update(dt) end
  M.place(e)
  if cut and cut.fadeA ~= cut.fadeTo then
    if (cut.fadeRate or 0) <= 0 then cut.fadeA = cut.fadeTo
    elseif cut.fadeA < cut.fadeTo then cut.fadeA = math.min(cut.fadeTo, cut.fadeA + cut.fadeRate * dt)
    else cut.fadeA = math.max(cut.fadeTo, cut.fadeA - cut.fadeRate * dt) end
  end
end

-- the camera's row-major view-projection at the scene's frame
function M.viewProj(e, vw, vh)
  local MM = require("src.colosseum.render.ModelMesh")
  local EC = require("src.colosseum.EventCamera")
  local fr = math.min(e.t, e.cam.frames or e.t)
  local ex, ey, ez, ax, ay, az, fov = EC.at(e.cam, fr)
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  return MM.mul4(MM.perspective(math.rad(fov or 50), vw / vh, M.NEAR, M.FAR), view), view
end

-- ---- xd47s: THE CROSSING'S DISTANCE HAZE (the room's own GX fog) ---------------------------------------------
-- FROM DATA: move_demo_C's scene_data fog (GfxLightsImport, cache 33: type 2 = GX_FOG_PERSP_LIN, start 500, end
-- 10000, colour 0x40 grey = 0.251). CHECKED on Dolphin ky0 dump 31: the far sea band under the horizon is a flat
-- (62..64) grey = that colour, the cloud dome above it keeps its texture (it is the room's animated prop, 28,000 out:
-- linear fog ending at 10,000 would flatten it, so the dome is drawn without fog). GX perspective fog runs on the
-- EYE-SPACE depth (as GfxShaders' ngFog), so the port reads it back from the depth target: fog over the sea, the
-- island, ROBO KYOGRE and its wake; then the dome, depth-tested. M.FOG47 = false: the old unfogged scene.
M.FOG47 = true
M.SKY_HEIGHT47 = 2000 -- a prop taller than this is the sky dome (move_demo_C's prop: 20,607 high; the room tops at 260)

-- (pure) is a room prop record the sky dome?
function M.isSky47(pr)
  local b = pr and pr.bmax
  return type(b) == "table" and (b[2] or 0) > M.SKY_HEIGHT47 or false
end

-- (pure) GX_FOG_PERSP_LIN's amount at eye depth z: 0 before start, 1 past end
function M.fogAmount(fog, z)
  if not fog then return 0 end
  return math.max(0, math.min(1, (z - fog[1]) / math.max(1e-3, fog[2] - fog[1])))
end

-- (pure) eye depth from a [0, 1] depth-buffer value under ModelMesh.perspective(near, far)
function M.eyeDepth(d, near, far)
  local zn = d * 2 - 1
  return 2 * far * near / ((far + near) - zn * (far - near))
end

-- the room's fog { start, end, r, g, b } (GfxLights.fog of move_demo_C's record) or nil
function M.roomFog(f, e)
  if e.fog47 == nil then
    local GL = require("src.colosseum.render.gfx.GfxLights")
    local LI = require("src.colosseum.GfxLightsImport")
    local doc = GL.load(f.cache)
    local rr = e.roomRec
    local rec = doc and rr and LI.find(doc, rr.archive, rr.name) or nil
    local fog = GL.fog(rec)
    e.fog47 = (fog and (fog.type == nil or fog.type == 2)) and fog or false -- only the linear kind is drawn
  end
  return e.fog47 or nil
end

local depthOk47
function M.depthCanvas(f, vw, vh)
  local g = love.graphics
  if depthOk47 == nil then
    local okF, fm = pcall(g.getCanvasFormats, true)
    depthOk47 = (okF and type(fm) == "table" and (fm.depth24 and "depth24" or fm.depth32f and "depth32f")) or false
  end
  if not depthOk47 then return nil end -- (no readable depth on this GPU: no haze)
  local dc = f.kyoDepth47
  if not dc or dc:getWidth() ~= vw or dc:getHeight() ~= vh then
    local ok, c = pcall(g.newCanvas, vw, vh, { format = depthOk47, readable = true, dpiscale = 1 })
    if not ok then depthOk47 = false; return nil end
    dc = c; f.kyoDepth47 = dc
  end
  return dc
end

-- The SEA writes no depth (a translucent surface: run k47c fogged nothing at the horizon), so a pixel's eye depth is
-- the nearer of the depth target's and the view ray's hit on the sea plane y = M.SEA_Y47 (move_demo_C's sea: bmin y
-- -0.009; RECONSTRUCTED: the surface taken as flat for the fog distance).
M.SEA_Y47 = 0
-- (pure) eye depth of the sea plane along a view ray: eye height ey, the ray's y per unit of eye depth dy; nil = no hit
function M.seaDepth(ey, dy, seaY)
  if not dy or dy >= -1e-6 then return nil end
  local t = ((seaY or 0) - ey) / dy
  return t > 0 and t or nil
end
-- the camera's eye and its unit forward / right / up and the half-view tangents (the fog pass's rays)
function M.camBasis(e, vw, vh)
  local EC = require("src.colosseum.EventCamera")
  local fr = math.min(e.t, e.cam.frames or e.t)
  local ex, ey, ez, ax, ay, az, fov = EC.at(e.cam, fr)
  local fx, fy, fz = ax - ex, ay - ey, az - ez
  local l = math.sqrt(fx * fx + fy * fy + fz * fz); if l < 1e-6 then return nil end
  fx, fy, fz = fx / l, fy / l, fz / l
  local rx, rz = -fz, fx -- f x (0, 1, 0)
  local rl = math.sqrt(rx * rx + rz * rz); if rl < 1e-6 then rx, rz, rl = 1, 0, 1 end
  rx, rz = rx / rl, rz / rl
  local ux, uy, uz = -rz * fy, rz * fx - rx * fz, rx * fy -- r x f
  local ty = math.tan(math.rad(fov or 50) / 2)
  return { ex, ey, ez }, { fx, fy, fz }, { rx, 0, rz }, { ux, uy, uz }, { ty * vw / vh, ty }
end

local fogShader47
local FOG_SRC47 = [[
extern number fNear;
extern number fFar;
extern vec2 fRange;
extern vec3 fCol;
extern vec3 fEye;
extern vec3 fFwd;
extern vec3 fRight;
extern vec3 fUp;
extern vec2 fTan;
extern number fSeaY;
vec4 effect(vec4 colour, Image tex, vec2 tc, vec2 sc) {
  number d = Texel(tex, tc).r;
  number z = 1.0e9;
  if (d < 0.999999) {
    number zn = d * 2.0 - 1.0;
    z = 2.0 * fFar * fNear / ((fFar + fNear) - zn * (fFar - fNear));
  }
  vec3 dir = fFwd + (tc.x * 2.0 - 1.0) * fTan.x * fRight + (1.0 - tc.y * 2.0) * fTan.y * fUp;
  if (dir.y < -0.000001) {
    number t = (fSeaY - fEye.y) / dir.y;
    if (t > 0.0) z = min(z, t);
  }
  if (z > 1.0e8) return vec4(0.0);
  number a = clamp((z - fRange.x) / max(fRange.y - fRange.x, 0.001), 0.0, 1.0);
  return vec4(fCol, a);
}
]]
function M.fogPass(cv, dc, fog, vw, vh, cam)
  local g = love.graphics
  if fogShader47 == nil then
    local ok, sh = pcall(g.newShader, FOG_SRC47)
    fogShader47 = ok and sh or false
    if not ok then M.stats.fogErr47 = tostring(sh) end
  end
  if not fogShader47 then return end
  g.setCanvas(cv)
  g.setDepthMode("always", false)
  g.setShader(fogShader47)
  fogShader47:send("fNear", M.NEAR); fogShader47:send("fFar", M.FAR)
  fogShader47:send("fRange", { fog[1], fog[2] }); fogShader47:send("fCol", { fog[3], fog[4], fog[5] })
  if not cam then g.setShader(); return end
  fogShader47:send("fEye", cam[1]); fogShader47:send("fFwd", cam[2]); fogShader47:send("fRight", cam[3])
  fogShader47:send("fUp", cam[4]); fogShader47:send("fTan", cam[5]); fogShader47:send("fSeaY", M.SEA_Y47)
  g.setBlendMode("alpha", "alphamultiply")
  g.setColor(1, 1, 1, 1)
  g.origin()
  g.draw(dc, 0, 0)
  g.setShader()
  M.stats.fog47 = (M.stats.fog47 or 0) + 1
end

function M.draw3d(f, L)
  local e = f.kyo45
  local Field = require("src.colosseum.field.Field")
  local scale = Field.SCALES and Field.SCALES[f.scaleIx] or 1
  local vw, vh = math.max(16, math.floor(L.view.w * scale)), math.max(16, math.floor(L.view.h * scale))
  if not f.canvas or f.canvas:getWidth() ~= vw or f.canvas:getHeight() ~= vh then
    f.canvas = love.graphics.newCanvas(vw, vh, { dpiscale = 1 })
  end
  local g = love.graphics
  local DG = require("src.colosseum.render.DrawGuard")
  local dg0 = DG.depth()
  g.push("all")
  -- xd47s: the room's fog (M.fogPass) needs a READABLE depth target; without one the scene draws as before
  local fog = M.FOG47 and M.roomFog(f, e)
  local dc = fog and M.depthCanvas(f, vw, vh)
  local cv = f.canvas -- xd47s: with the readable depth, a colour target without MSAA (run k47b: "All Canvases must have the same MSAA value")
  if dc then
    if not f.kyoCol47 or f.kyoCol47:getWidth() ~= vw or f.kyoCol47:getHeight() ~= vh then
      local okC, c = pcall(g.newCanvas, vw, vh, { dpiscale = 1, msaa = 0 })
      f.kyoCol47 = okC and c or nil
    end
    if f.kyoCol47 then cv = f.kyoCol47 else dc = nil end
  end
  if dc then g.setCanvas({ cv, depthstencil = dc }) else g.setCanvas({ cv, depth = true }) end -- xd47s
  -- (the room's GfxLights fog through Gfx.bind with f.rec swapped was tried: run k45c lost the actors and greyed the
  -- sky - not used; the scene draws as the field's plain pass)
  do local r, gg, b = require("src.colosseum.models.ClearColour").get({ 0.36, 0.42, 0.5 }); g.clear(r, gg, b, 1, true, 1) end
  local vp, view = M.viewProj(e, vw, vh)
  f.viewProj, f.viewMat = vp, view
  local opts = { flipY = -1, texMatrix = true }
  if e.room then pcall(e.room.draw, e.room, vp, { flipY = -1, texMatrix = true, view = view, noCull = f.noCull }) end
  for _, a in ipairs(e.props) do if not (dc and a.sky47) then pcall(a.draw, a, vp, view, opts) end end -- xd47s: the sky after the fog
  pcall(e.kyogre.draw, e.kyogre, vp, view, opts)
  if e.wake then pcall(e.wake.draw, e.wake, vp, view, opts) end
  if dc then -- xd47s: fog over what is drawn (sea, island, ROBO KYOGRE, wake), then the unfogged sky dome, depth-tested
    local okB, ce, cf, cr, cu, ct = pcall(M.camBasis, e, vw, vh)
    local okP, errP = pcall(M.fogPass, cv, dc, fog, vw, vh, (okB and ce) and { ce, cf, cr, cu, ct } or nil)
    if not okP then M.stats.fogErr47 = tostring(errP) end
    g.setCanvas({ cv, depthstencil = dc })
    g.setDepthMode("lequal", true)
    for _, a in ipairs(e.props) do if a.sky47 then pcall(a.draw, a, vp, view, opts) end end
  end
  g.setCanvas()
  g.pop()
  DG.unwind(dg0)
  g.setColor(1, 1, 1)
  cv:setFilter("linear", "linear")
  g.draw(cv, L.view.x, L.view.y, 0, L.view.w / vw, L.view.h / vh) -- xd47s: cv (f.canvas without the haze)
end

-- the field frozen under the scene floor: no walking, no scripts; the fade and the music run
function M.hook(f)
  if f._xd45hook then return end
  f._xd45hook = true
  local oUpdate, oDraw3d = f.update, f.draw3d
  f.update = function(self, dt, ...)
    if self.kyo45 then
      local s = self.scripts
      local ok, err = pcall(M.update, s, dt)
      if not ok then log(s, "update: " .. tostring(err)); local e = self.kyo45; self.kyo45 = nil; if s then s.kyo45 = nil; pcall(finish, s, e) end end
      pcall(function() require("src.xd.XdMusic").update(dt) end)
      pcall(function() require("src.colosseum.ColosseumAudio").update() end)
      return
    end
    return oUpdate(self, dt, ...)
  end
  f.draw3d = function(self, L, ...)
    if self.kyo45 then
      local ok, err = pcall(M.draw3d, self, L)
      if ok then return end
      log(self.scripts, "draw: " .. tostring(err))
      self.kyo45 = nil
    end
    return oDraw3d(self, L, ...)
  end
  for _, name in ipairs({ "keypressed", "gamepadpressed", "touchpressed" }) do
    local o = f[name]
    if o then f[name] = function(self, ...) if self.kyo45 then return end return o(self, ...) end end
  end
end

return M
