-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WALKING POKeMON (FOLLOW round 1, user 2026-12-19: "create walking animations for all Pokemon that would need them
-- ... follow the player and be seen by others when playing online"): THE LEAD POKeMON FOLLOWS WES.
--
--   * WHO: the first party member that is not an EGG and not fainted. Its battle model from the user's cache (the
--     species -> model table, FieldSummary17.archiveFor; a shiny one's own model or recolour, battle/Shiny1Look), its
--     idle clip (the .pkx motion row 0) by reference; the WALK is generated on its own skeleton (follow/FollowRig finds
--     legs / spine at run time, follow/FollowGait moves them, follow/FollowPlans says how the species gets about).
--     A species whose FIELD model has its own walk / run clips (the character table: Plusle's prasle_b1) walks with
--     the disc's clips instead.
--   * WHERE: on Wes's own trail (his positions every TRAIL_STEP u), GAP u of path behind him - it takes his turns,
--     his doors and stairs; the room's floor under it (FieldCollision.floorAt); it collides with nothing and blocks
--     nobody (not a field NPC: scripts, talk lists, sight and collision never see it). Walk / run / idle blend by its
--     speed. A room change puts it behind Wes (where the room has floor near his height, else at his heels) with the
--     BALL FLASH; so does a party order change (the new lead comes out).
--   * WHEN NOT: a battle, a scene (the script's lock, an event fade, the + scene camera), riding the bike, Wes hidden,
--     SURF for a species that cannot swim or fly (it goes back in its BALL, the flash; swimmers swim behind, flyers fly
--     over the water), DIVE for one that cannot swim, the surf POKeMON itself (it carries Wes).
--   * SIZE: big species are scaled down to fit doors and corridors (height <= MAX_H, length / width <= MAX_W).
--   * TALK: A facing it (no person in front) -> a line by its mood (friendship, HP, a Shadow's closed heart), it turns
--     to Wes and hops.
--   * SHADOW: a lead with a Shadow id is drawn darker in violet with dark smoke rising off it.
--   * OPTION: OPTIONS > TEXT & GAMEPLAY > WALKING POKeMON: AUTO (on in COLOSSEUM+, off in the original game), ON, OFF.
--   * ONLINE (follow/FollowNet): its species / shiny / Shadow ride in the look's key; other players see it walk behind
--     you with the same generated walk.
--   * PHONES: culled off screen, no gait past LOD_FAR u from the camera, the draw distance (Gfx.lodSkip) as for people.
-- Hooks: one line each in Field:update / draw3d, road/RoadPatch.draw3d, hm/HmGround.draw3d; FieldEvents.pressA wrapped.
-- No disc data in here: the models / clips are the user's cache, the plan table and lines are original.

local M = {}
M.ENABLED = true
M.TRAIL_STEP = 2.0
M.TRAIL_MAX = 400       -- u of trail kept
M.GAP = 14              -- u of path between Wes's heels and the follower (plus both radii; plus 10 behind Rui)
M.SNAP = 140            -- further than this from its target: put there
M.MAX_H, M.MAX_W = 19, 26
M.MIN_H = 2.6           -- the smallest are shown at least this tall
M.LOD_FAR = 260
M.DISC_MIN_FRAMES = 16
M.SYNC_LOAD = false   -- FOLLOW r2: true = the old one-go load (tests)
M.LOAD_CAP = 5        -- s: a load not ready by then is done in one go
M.LIFT_VY, M.LIFT_R = 6, 12   -- FOLLOW r2: Wes rising / sinking faster than this (u/s) with no step across = a lift; a follower within its gap + this rides
M.LEVEL_GAP, M.LEVEL_WAIT = 18, 1.0 -- left on another level (a ladder, a ledge) this far for this long while Wes stands his level: it comes out beside him  -- a field row's walk clip shorter than this is no walk (Torchic's row names an eye clip)
M.FLASH = 0.38          -- the ball flash (s)
M.TALK_REACH = 14
M.SHADOW_TINT = { 0.62, 0.46, 0.78 }
M.SHADOW_RC = { s = { 0, 1, 2, 3 }, c = { 0x3C, 0x28, 0x4E, 0x7F } } -- 0x7F = x1 (Shiny1Look.apply)
M.stats = { builds = 0, rigs = 0, draws = 0, culled = 0, flashes = 0, talks = 0, hidden = 0, swaps = 0, rooms = 0, discWalk = 0,
  ghosts = 0, ghostDraws = 0, errors = 0 }
M.rigs = {}             -- rec.file -> rig (FollowRig.analyze), kept across rooms
M.cost = { tick = 0, draw = 0, build = 0, model = 0, rig = 0 } -- ms (tick / draw smoothed; the last build, its model load and rig)
M.state = nil

local Plans = require("src.colosseum.follow.FollowPlans")
local Gait = require("src.colosseum.follow.FollowGait")
local Rig = require("src.colosseum.follow.FollowRig")
local sin, cos, atan2, sqrt, max, min, abs, pi = math.sin, math.cos, math.atan2, math.sqrt, math.max, math.min, math.abs, math.pi

local function log(fmt, ...) local a = { ... }; pcall(function() require("src.core.Logger").info("colosseum follow: " .. fmt, unpack(a)) end) end
local function angDiff(a, b) local d = (b - a) % 360; if d > 180 then d = d - 360 end; return d end
M.angDiff = angDiff

-- ---- the option -----------------------------------------------------------------------------------
function M.plusActive()
  local PB = package.loaded["src.colosseum.plus.PlusBoot"]
  return PB ~= nil and PB.active ~= nil and PB.active ~= false
end
function M.optionValue()
  local ok, v = pcall(function()
    local S = require("src.colosseum.ColoOptionsSettings")
    return S.get(S.load(), "followers")
  end)
  return ok and v or "auto"
end
-- pure: the option's value + a + run -> on?
function M.wanted(value, plus)
  if value == "on" or value == true then return true end
  if value == "off" or value == false then return false end
  return plus == true
end
function M.enabled() return M.ENABLED and M.wanted(M.optionValue(), M.plusActive()) end

-- ---- the lead -----------------------------------------------------------------------------------------
local function partyOf(f) local s = f and f.scripts and f.scripts.shop; return s and s.st and s.st.party or nil end
M.partyOf = partyOf
function M.isEgg(m) return type(m) == "table" and (m.egg == true or m.isEgg == true or m.species == 412) end
-- pure: the member that follows (first not egg, HP > 0)
function M.lead(party)
  for _, m in ipairs(party or {}) do
    if type(m) == "table" and m.species and not M.isEgg(m) and (m.hp == nil or m.hp > 0) then return m end
  end
  return nil
end
local function isShiny(m)
  local ok, S1 = pcall(require, "src.colosseum.runmodes.Shiny1")
  if ok and S1.isShiny then local ok2, v = pcall(S1.isShiny, m); if ok2 then return v == true end end
  return m and m.shiny == true
end
function M.keyOf(m)
  if not m then return nil end
  return ("%d:%d:%s:%s"):format(m.species or 0, m.pid or 0, isShiny(m) and "s" or "-", m.shadow and "d" or "-")
end

-- ---- models ------------------------------------------------------------------------------------------
local function pkxData(f)
  if f._follow1Pkx ~= nil then return f._follow1Pkx or nil end
  local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.PkxImport").PATH)
  f._follow1Pkx = ok and type(v) == "table" and v or false
  if not f._follow1Pkx and (package.loaded["src.xd.XdBattle"] or package.loaded["src.xd.XdApp"]) then -- fgait3 (seen in the app: WALKING POKEMON = ON showed nothing in XD): XD keeps its species -> model table (the same shape) in its battle data
    local okX, d = pcall(function() return require("src.xd.XdBattle").data(f) end)
    local pk = okX and type(d) == "table" and d.pkx
    if type(pk) == "table" and pk.species then f._follow1Pkx = pk end
  end
  return f._follow1Pkx or nil
end
M.pkxData = pkxData
-- fgait3: a species' ordinary model; XD: a Shadow LUGIA's dark one (xd/Xd28Dark's rule)
local function baseArchive(d, m)
  local dk = package.loaded["src.xd.Xd28Dark"]
  if dk and dk.archive then local ok, a = pcall(dk.archive, d, m); if ok and a then return a end end
  return require("src.colosseum.field.FieldSummary17").archiveFor(d, m.species, m.pid or 0)
end
local function findRec(f, archive)
  for _, rec in ipairs(f.index and f.index.pokemon or {}) do if rec.archive == archive then return rec end end
  return nil
end

-- the disc's own walking field model of a species, if any (a character row named after the model whose walk slot is
-- not its idle: the field's walking POKeMON)
function M.discWalker(f, archive)
  if not (archive and f.index and f.index.characters) then return nil end
  local base = archive:gsub("^pkx_", "")
  for id, row in pairs(f.index.characters) do
    if type(row) == "table" and (row.name == base or row.name == base .. "_b1") and row.slots and row.slots[2]
      and row.slots[2] >= 0 and row.slots[2] ~= row.slots[1] then
      local rec = f.modelRec and f:modelRec(row.name, "field_common")
      local frames = rec and rec.clips and rec.clips[row.slots[2] + 1]
      if rec and rec.anim and (frames == nil or frames >= M.DISC_MIN_FRAMES) then return rec, row, id end
    end
  end
  return nil
end

-- the rig of a model (cached by file): the idle posed at frame 0, the CPU skin buffers sampled
function M.rigOf(m, idleClip, dex)
  local file = m.rec and m.rec.file
  -- FIX-PLUS round 1: the cache is per file AND pose clip - a field POKeMON (FollowWild) attached mid-walk / with no idle
  -- posed its rig on another clip (no sitting / crouch seen), and the lead of that species then never stood up to walk
  if file then file = file .. "|" .. (idleClip and tostring(idleClip) or "rest") end
  if file and M.rigs[file] ~= nil then return M.rigs[file] or nil end
  local mesh = m.mesh
  local skin = mesh and mesh.skin
  local sk = skin and skin.skeleton
  if not (sk and skin.basePtr and skin.skinPtr and skin.n) then return nil end
  local ffi = require("ffi")
  local vf = ffi.cast("const float*", skin.basePtr)
  local sp = skin.skinPtr
  local pal = sk:pose(idleClip, 0)
  local copy = {}
  for i = 1, #pal do copy[i] = pal[i] end
  local function getV(v)
    local o, s = v * 7, v * 8
    return vf[o], vf[o + 1], vf[o + 2], sp[s], sp[s + 1], sp[s + 2], sp[s + 3], sp[s + 4], sp[s + 5], sp[s + 6], sp[s + 7]
  end
  local ok, rig = pcall(Rig.analyze, sk, copy, skin.n, getV, dex)
  sk:pose(nil, 0)
  if file then M.rigs[file] = ok and rig or false end
  M.stats.rigs = M.stats.rigs + 1
  if not ok then M.lastError = "rig: " .. tostring(rig); return nil end
  return rig
end

-- pure: the follower's scale for a rig's size (fits doors / corridors; the tiny ones a little bigger)
function M.scaleFor(h, len, wid)
  h, len, wid = h or 6, len or 6, wid or 6
  local s = 1
  if h > M.MAX_H then s = min(s, M.MAX_H / h) end
  local w = max(len, wid)
  if w * s > M.MAX_W then s = min(s, M.MAX_W / w) end
  if h * s < M.MIN_H then s = min(1.8, M.MIN_H / max(0.1, h)) end
  return s
end

-- build the follower body for member m in field f -> body or nil, why
-- FOLLOW r2: the model record(s) a member's follower is built from (the disc's field walker, else its battle model)
function M.recFor(f, m)
  local S17 = require("src.colosseum.field.FieldSummary17")
  local d = pkxData(f)
  if not (d and m) then return nil end
  local shiny = isShiny(m)
  local archive
  if shiny then
    local okR, rare = pcall(function() return require("src.colosseum.battle.Shiny1Look").rareFor(f, m.species) end)
    if okR and rare then archive = rare end
  end
  local base = baseArchive(d, m) -- fgait3
  archive = archive or base
  local wrec = M.discWalker(f, base)
  if wrec and not (shiny and archive ~= base) then return wrec end
  return archive and findRec(f, archive)
end

-- fgait3: has this species a standing frame picked by eye (FollowStand.PICK)? (SNORLAX lies, its rig does not read as sitting)
function M.standPick(dex)
  local ok, N = pcall(require, "src.colosseum.follow.FollowStand")
  return ok and N.PICK[dex or 0] ~= nil
end

function M.build(f, m)
  local FA = require("src.colosseum.field.FieldActor")
  local S17 = require("src.colosseum.field.FieldSummary17")
  local d = pkxData(f)
  if not d then return nil, "no pkx table" end
  local shiny = isShiny(m)
  local archive
  if shiny then
    local okR, rare = pcall(function() return require("src.colosseum.battle.Shiny1Look").rareFor(f, m.species) end)
    if okR and rare then archive = rare end
  end
  local base = baseArchive(d, m) -- fgait3
  archive = archive or base
  local code, swims, dex = Plans.of(m.species)
  local body = { member = m, species = m.species, dex = dex, code = code, swims = swims, archive = archive, shiny = shiny,
    shadow = m.shadow ~= nil and m.shadow ~= false and m.shadow ~= 0 }
  -- the disc's own walker (by the ordinary model's name)
  local wrec, wrow = M.discWalker(f, base)
  if wrec and not (shiny and archive ~= base) then
    local okM, wm = pcall(FA.model, f, wrec)
    if okM and wm and wm.mesh then
      body.disc, body.m, body.row = true, wm, wrow
      body.actor = FA.new(wm, wrow, 0, 0, 0, 0)
      body.rig = { height = (wrec.bmax and wrec.bmin) and (wrec.bmax[2] - wrec.bmin[2]) or 8, length = 6, width = 6, ground = 0 }
      body.scale = 1
      body.ground = 0
      body.hover = 0
      M.stats.discWalk = M.stats.discWalk + 1
      M.stats.builds = M.stats.builds + 1
      return body
    end
  end
  local t0 = os.clock()
  local rec = archive and findRec(f, archive)
  if not rec then return nil, "no model " .. tostring(archive) end
  local okM, mm = pcall(FA.model, f, rec)
  M.cost.model = (os.clock() - t0) * 1000
  if not (okM and mm and mm.mesh) then return nil, "model " .. tostring(archive) .. ": " .. tostring(mm and mm.err) end
  local info = d.models and d.models[archive]
  local mr = info and info.mot and info.mot[0]
  local idleIx = mr and mr.a and mr.a[1] and mr.a[1] + 1 or nil
  local idle = idleIx and FA.clip(mm, idleIx) or nil
  if not idle then idleIx = FA.roleClip(mm, nil, "idle"); idle = idleIx and FA.clip(mm, idleIx) or nil end
  local a = FA.new(mm, nil, 0, 0, 0, 0)
  a.clip, a.clipIx, a.frame, a.role = idle or false, idleIx, 0, "idle"
  a.archive, a.info = archive, info
  body.m, body.actor = mm, a
  local t1 = os.clock()
  local rig = M.rigOf(mm, idle, dex)
  M.cost.rig = (os.clock() - t1) * 1000
  if not rig then
    local hh = (rec.bmax and rec.bmin) and (rec.bmax[2] - rec.bmin[2]) or 8
    rig = { height = hh, length = hh, width = hh, ground = 0, legs = {}, tail = {} }
  end
  body.rig = rig
  body.scale = M.scaleFor(rig.height, rig.length, rig.width)
  -- floaters keep (some of) their battle hover, the walkers stand their lowest point on the floor
  local airborne = Plans.AIRBORNE[code]
  body.ground = rig.ground or 0
  local hov = 0
  if airborne then
    local P = Gait.PLAN[code]
    hov = max(rig.ground or 0, (P.hover or 0.3) * rig.height)
    hov = min(hov, rig.height * 1.2, 22 / max(0.2, body.scale))
  end
  -- cphover1: the seat by follow/FollowHover - a levitator floats a modest gap (not its whole battle height), a bird
  -- whose idle has its wings folded stands on its feet and walks as a biped; the idle's lowest point over the clip
  do
    local okH, Hov = pcall(require, "src.colosseum.follow.FollowHover")
    if okH and not Hov.OFF then
      local seat = Hov.seat(rig, code, dex, Hov.lowOf(mm, idle))
      body.seat = seat
      body.ground = seat.low
      hov = (Hov.capped(seat, body.scale))
      if seat.cls == "ground" and code == "w" then body.code = "b"; code = "b" end -- (a perched bird walks, no flap)
    end
  end -- cphover1
  body.hover = hov
  body.gait = Gait.new(rig, code)
  body.gait.scale = body.scale
  body.gait.ground = body.ground -- fgait2: the model height that stands on the floor
  -- follow5 (user 2026-12-22: "check their battle animations to see if there are good walking poses"): the battle
  -- clips are surveyed for a walk (follow/FollowClips: a clip cut that loops as a walk, else the legs' own poses); the
  -- job runs a few ms a frame (M.tickInner), the generated gait walks meanwhile and stays where nothing is found
  do
    local okC, Clips = pcall(require, "src.colosseum.follow.FollowClips")
    if okC and M.BATTLE_CLIPS ~= false then
      local sit = body.gait.sit
      local okJ, job = pcall(Clips.job, mm, info, rig, code, idleIx, idle, { sitLift = sit and not sit.pitch and sit.lift or 0, noKeys = (sit and sit.pitch) and true or nil,
        stand = (rig.sitting or (sit and (sit.pitch or not sit.crouch)) or M.standPick(dex)) and true or nil, dex = dex }) -- fgait2: + a sitter's standing frame; fgait3: + one picked by eye
      if okJ then body.clipJob = job; if M.SYNC_CLIPS then M.clipStep(body, nil) end end
    end
  end
  if shiny and archive == base then
    local okC, rc = pcall(function() return require("src.colosseum.battle.Shiny1Look").recolour(f, archive) end)
    if okC then body.recolour = rc end
  end
  M.stats.builds = M.stats.builds + 1
  return body
end

-- follow5: step a body's battle-clip survey (budget s; nil = to the end) and take its result: a clip cut that loops
-- as a walk (body.clipWalk, played by distance) or the legs' poses (FollowGait.setKeys)
M.CLIP_BUDGET = 0.003
function M.clipStep(body, budget)
  local job = body and body.clipJob
  if not job then return end
  local okS, res = pcall(job, budget)
  if not okS then body.clipJob = nil; M.lastError = "clips: " .. tostring(res); return end
  if not res then return end
  body.clipJob = nil
  body.clips = res
  if res.walk and res.walk.ix then
    local FA = require("src.colosseum.field.FieldActor")
    local c = FA.clip(body.m, res.walk.ix)
    if c then body.clipWalk = { clip = c, win = res.walk, phase = 0 }; M.stats.clipWalks = (M.stats.clipWalks or 0) + 1 end
  elseif res.keys and body.gait then
    -- the poses must walk (Gait.verifyKeys: lift, alternation, planted feet travel back with the body), else generated
    local sk = body.m and body.m.mesh and body.m.mesh.skin and body.m.mesh.skin.skeleton
    if M.keysFor(body.gait, sk, res, body.actor and body.actor.clip or nil, body.dex) then M.stats.keyWalks = (M.stats.keyWalks or 0) + 1
    else M.stats.genWalks = (M.stats.genWalks or 0) + 1 end
  else M.stats.genWalks = (M.stats.genWalks or 0) + 1 end
  if res.stand and body.gait then local okS, on = pcall(require("src.colosseum.follow.FollowStand").apply, body.gait, res.stand); if okS and on then M.stats.stands = (M.stats.stands or 0) + 1; M.standScale(body, res.stand) elseif not okS then M.lastError = "stand: " .. tostring(on) end end -- fgait2
  if res.idle and res.idleBind and body.actor then
    local FA = require("src.colosseum.field.FieldActor")
    local c = FA.clip(body.m, res.idle)
    if c then body.actor.clip, body.actor.clipIx = c, res.idle end
  end
end

-- follow6: a survey result's poses on a gait - the walk check (Gait.verifyKeys) runs once per model and gait scale and
-- its outcome (the measured stride / strokes, the cadence it walks at) is kept on the result, so another body of the
-- same model (a wild one - follow/FollowWild -, another player's follower) walks the same. -> keyed?
-- fgait3: one much taller standing than lying (SNORLAX) still fits the doors and does not hide Wes: the follower's size
-- limit by its standing height (a wild one, whose size is WildField's, has no body.scale of ours and is left alone)
function M.standScale(body, stand)
  local h = stand and stand.rig and stand.rig.height
  if not (h and body.scale and body.rig and h > 1.25 * body.rig.height) then return end
  if h * body.scale > M.MAX_H then
    body.scale = M.MAX_H / h
    if body.gait then body.gait.scale = body.scale end
  end
end
function M.keysFor(gait, sk, res, idleClip, dex)
  local Clips = require("src.colosseum.follow.FollowClips")
  if not (gait and res and res.keys) or Clips.AUDIT_OUT[dex or 0] then return false end
  if gait.v2 and Gait.Stride.ON and Gait.Stride.OVER_KEYS then return false end -- fgait2: placed feet and bending knees look better than the clips' blended leg poses (film: all 25 keyed species)
  if not Gait.setKeys(gait, res.keys, res.keysRun) then return false end
  if not sk then return true end -- (no skeleton to check on: as given)
  res.vc = res.vc or {}
  local k = ("%.2f"):format(gait.scale or 1)
  local v = res.vc[k]
  if v == nil then
    local ok, why = Gait.verifyKeys(sk, gait, idleClip)
    v = ok and { stride = gait.stride, sweep = gait.keySweep, cad = gait.keyCadence } or { why = why }
    res.vc[k] = v
    res.verified, res.verifyWhy = ok, why
  end
  if v.stride then gait.stride, gait.keySweep, gait.keyCadence = v.stride, v.sweep, v.cad; return true end
  Gait.clearKeys(gait)
  return false
end

-- ---- the actor's matrix ------------------------------------------------------------------------
-- row-major 4x4: T(x, y, z) * Ry(facing + yaw) * Rx(pitch) * Rz(roll) * S(sxz, sy, sxz) * T(0, lift, 0)
function M.matrix(x, y, z, facingDeg, yaw, pitch, roll, s, sy, sxz, lift, side, fwd, sz, out) -- cpcanim4: + out -- fgait2: + fwd (u ahead), sz (length scale)
  local fy = math.rad(facingDeg) + (yaw or 0)
  local cy, sy_ = cos(fy), sin(fy)
  local cp, sp = cos(pitch or 0), sin(pitch or 0)
  local cr, sr = cos(roll or 0), sin(roll or 0)
  -- R = Ry * Rx * Rz
  local a11, a12, a13 = cy, sy_ * sp, sy_ * cp
  local a21, a22, a23 = 0, cp, -sp
  local a31, a32, a33 = -sy_, cy * sp, cy * cp
  local r11, r12, r13 = a11 * cr + a12 * sr, -a11 * sr + a12 * cr, a13
  local r21, r22, r23 = a21 * cr + a22 * sr, -a21 * sr + a22 * cr, a23
  local r31, r32, r33 = a31 * cr + a32 * sr, -a31 * sr + a32 * cr, a33
  local kx, ky = s * (sxz or 1), s * (sy or 1)
  local l = lift or 0
  local sd = side or 0 -- FOLLOW r2: a sideways offset in the model's own x (a serpent's slither)
  if out then -- cpcanim4: the caller's own table, filled again (the cinematics' layer: one matrix a POKeMON, not one a frame)
    local kz, fd = kx * (sz or 1), s * (fwd or 0)
    out[1], out[2], out[3], out[4] = r11 * kx, r12 * ky, r13 * kz, x + r12 * ky * l + r11 * kx * sd + r13 * fd
    out[5], out[6], out[7], out[8] = r21 * kx, r22 * ky, r23 * kz, y + r22 * ky * l + r21 * kx * sd + r23 * fd
    out[9], out[10], out[11], out[12] = r31 * kx, r32 * ky, r33 * kz, z + r32 * ky * l + r31 * kx * sd + r33 * fd
    out[13], out[14], out[15], out[16] = 0, 0, 0, 1
    return out
  end
  if fwd or sz then -- fgait2
    local kz, fd = kx * (sz or 1), s * (fwd or 0)
    return { r11 * kx, r12 * ky, r13 * kz, x + r12 * ky * l + r11 * kx * sd + r13 * fd,
             r21 * kx, r22 * ky, r23 * kz, y + r22 * ky * l + r21 * kx * sd + r23 * fd,
             r31 * kx, r32 * ky, r33 * kz, z + r32 * ky * l + r31 * kx * sd + r33 * fd,
             0, 0, 0, 1 }
  end
  return { r11 * kx, r12 * ky, r13 * kx, x + r12 * ky * l + r11 * kx * sd,
           r21 * kx, r22 * ky, r23 * kx, y + r22 * ky * l + r21 * kx * sd,
           r31 * kx, r32 * ky, r33 * kx, z + r32 * ky * l + r31 * kx * sd,
           0, 0, 0, 1 }
end

-- ---- a FOLLOWER (the player's, or a ghost's) -----------------------------------------------------------
-- fo = { body, x, y, z, facing, trail = { {x, z, y} newest first }, ... }
local function floorFor(f, x, z, y)
  local coll = f.coll
  if f._ev34 or not coll then return y end
  local okF, fy = pcall(coll.floorAt, coll, x, z, y + 10, 0)
  if okF and fy and fy > y - 40 then return fy end
  local okT, ty = pcall(coll.floorAt, coll, x, z, y + 40, 0)
  if okT and ty and ty > y - 60 then return ty end
  return y
end
M.floorFor = floorFor

-- pure: push a leader point onto a trail (newest first) when it moved TRAIL_STEP; trims to TRAIL_MAX of path
function M.trailPush(trail, x, z, y)
  local h = trail[1]
  if h and (h[1] - x) ^ 2 + (h[2] - z) ^ 2 < M.TRAIL_STEP * M.TRAIL_STEP then return false end
  table.insert(trail, 1, { x, z, y })
  local len, n = 0, #trail
  for i = 2, n do
    len = len + sqrt((trail[i][1] - trail[i - 1][1]) ^ 2 + (trail[i][2] - trail[i - 1][2]) ^ 2)
    if len > M.TRAIL_MAX then for k = n, i + 1, -1 do trail[k] = nil end; break end
  end
  return true
end

-- pure: the point `gap` u of path behind the leader at (lx, lz) along the trail -> x, z, y (nil = not enough trail)
function M.trailPoint(trail, lx, lz, gap)
  local px, pz = lx, lz
  local left = gap
  for i = 1, #trail do
    local t = trail[i]
    local dx, dz = t[1] - px, t[2] - pz
    local d = sqrt(dx * dx + dz * dz)
    if d >= left and d > 1e-6 then
      local k = left / d
      return px + dx * k, pz + dz * k, t[3]
    end
    left = left - d
    px, pz = t[1], t[2]
  end
  return nil
end

-- one follower step toward the leader (lx, ly, lz, facing); returns the distance moved
function M.stepFollower(f, fo, lx, ly, lz, lfacing, gap, dt, lspeed)
  M.trailPush(fo.trail, lx, lz, ly)
  local tx, tz, ty = M.trailPoint(fo.trail, lx, lz, gap)
  if not tx then
    -- a fresh trail: stay where we are until the leader has walked away, or stand behind him
    if not fo.x then
      local r = math.rad(lfacing or 0)
      tx, tz, ty = lx - sin(r) * gap, lz - cos(r) * gap, ly
    else tx, tz, ty = fo.x, fo.z, fo.y end
  end
  if not fo.x then fo.x, fo.z, fo.y, fo.facing = tx, tz, ty or ly, lfacing or 0 end
  fo.trailY = ty -- FOLLOW r2: the height of the path it is on (a ledge / ladder it cannot take shows as a gap from its floor)
  local dx, dz = tx - fo.x, tz - fo.z
  local d = sqrt(dx * dx + dz * dz)
  local moved = 0
  if d > M.SNAP then
    -- put there (a warp, a fast travel): on free ground, not inside a prop (FOLLOW r2)
    local ny
    fo.x, fo.z, ny = M.freeSpot(f, tx, tz, ty or ly, M.radiusOf(fo.body), 10, lx, lz)
    fo.y = ny or floorFor(f, tx, tz, ty or ly)
  elseif d > 0.05 then
    local vmax = max(30, (lspeed or 0) * 1.25 + 20)
    local step = min(d, max(vmax * dt, d * min(1, dt * 7)))
    step = min(step, vmax * dt)
    fo.x, fo.z = fo.x + dx / d * step, fo.z + dz / d * step
    moved = step
    local want = math.deg(atan2(dx, dz))
    if step > 0.02 then
      local turn = 540 * dt
      local df = angDiff(fo.facing, want)
      fo.facing = abs(df) <= turn and want or (fo.facing + (df > 0 and turn or -turn))
    end
  end
  fo.y = floorFor(f, fo.x, fo.z, fo.y or ly)
  fo.speed = dt > 0 and moved / dt or 0
  fo.speedS = (fo.speedS or 0) + ((fo.speed or 0) - (fo.speedS or 0)) * min(1, dt * 10)
  -- standing: after a while it turns to look at the leader
  if moved < 0.01 then
    fo.still = (fo.still or 0) + dt
    if fo.still > 1.2 then
      local want = math.deg(atan2(lx - fo.x, lz - fo.z))
      local df = angDiff(fo.facing, want)
      local turn = 180 * dt
      if abs(df) > 25 then fo.facing = abs(df) <= turn and want or (fo.facing + (df > 0 and turn or -turn)) end
    end
  else fo.still = 0 end
  return moved
end

-- the gap for a body (its size, both radii)
function M.gapFor(body, rui)
  local r = 0
  if body and body.rig then r = 0.5 * max(body.rig.length or 4, body.rig.width or 4) * (body.scale or 1) end
  return M.GAP + min(r, 14) + (rui and 10 or 0)
end

-- animate the body for this frame (the disc walker's roles, or the gait)
function M.animate(fo, dt, moved)
  local b = fo.body
  if not b then return end
  local a = b.actor
  local sp = fo.speedS or 0
  if b.disc then
    local FA = require("src.colosseum.field.FieldActor")
    local runAt = require("src.colosseum.field.ColoWalk1").ON and 30 or 45 -- colowalk1: Wes runs at 43.3 u/s now (Path44's walk/run split n 1.5 = 30.4 u/s)
    local role = sp < 2 and "idle" or (sp < runAt and "walk" or "run")
    a:setRole(role)
    local cs = role ~= "idle" and FA.clipSpeed(a.m, a.clipIx) or nil
    a.rate = (cs and sp > 1) and max(0.5, min(2.2, sp / cs)) / (FA.CLIP_RATE or 1) or 1 -- fixcore1: the feet still match the ground at the actors' 0.5-a-tick clip rate
    a:update(dt)
    return
  end
  local g = b.gait
  g.mode = fo.mode or "land"
  if b.clipJob then M.clipStep(b, M.CLIP_BUDGET) end -- follow5
  Gait.track(g, fo.x, fo.z, fo.facing, fo.y) -- fgait2: the feet stay where they stand
  Gait.step(g, dt, moved or 0, sp, 30, 70)
  -- follow5: a clip cut that loops as a walk plays by the distance walked (one loop per stride: the feet do not skate)
  local cw = b.clipWalk
  if cw and g.mode == "land" then
    if sp > 2 then
      cw.phase = (cw.phase + (moved or 0) / max(0.5, (cw.win.stride or 4) * (b.scale or 1))) % 1
      a.clip, a.frame = cw.clip, require("src.colosseum.follow.FollowClips").frameAt(cw.win, cw.phase)
      cw.on = true
      return
    elseif cw.on then
      cw.on = false
      local FA = require("src.colosseum.field.FieldActor")
      a.clip = (a.clipIx and FA.clip(a.m, a.clipIx)) or a.clip
      a.frame = 0
    end
  end
  -- the idle plays on (faster wings for the flyers on the move)
  local P = g.P
  a.rate = Gait.clipRate(g)
  if a.clip then a:update(dt) end
  if fo.hop then
    fo.hop = fo.hop - dt
    if fo.hop <= 0 then fo.hop = nil end
  end
end

-- the actor's world matrix for this frame
function M.worldOf(fo)
  local b = fo.body
  local s = b.scale or 1
  local appear = fo.appear and max(0.05, min(1, fo.appear)) or 1
  s = s * appear
  if b.disc then
    return M.matrix(fo.x, fo.y, fo.z, fo.facing or 0, 0, 0, 0, s, 1, 1, 0)
  end
  local dy, pitch, roll, yaw, sy, sxz, side, fwd, sz = Gait.body(b.gait) -- fgait2: + fwd, sz
  if b.clipWalk and b.clipWalk.on then dy, pitch, roll, yaw, sy, sxz, side, fwd, sz = 0, 0, 0, 0, 1, 1, 0, nil, nil end -- follow5: the clip moves the body
  local extra = 0
  if fo.hop then extra = (b.rig.height or 6) * 0.35 * sin(pi * min(1, (0.45 - fo.hop) / 0.45)) end
  local base = fo.mode == "surf" and -(b.rig.height or 6) * 0.30 or (b.hover or 0) -- water2: half in the water, no hops
  if fo.mode == "surf" then extra = 0; dy = dy * 0.35 + (b.rig.height or 6) * 0.03 * sin((love and love.timer and love.timer.getTime() or 0) * 1.7) end
  if fo.mode == "dive" then base = (b.rig.height or 6) * 0.3 end
  -- the model's lowest point (or its hover) on the floor: lift = -ground + base + bob (model units, scaled)
  local lift = -(b.ground or 0) + base + dy + extra
  return M.matrix(fo.x, fo.y, fo.z, fo.facing or 0, yaw, pitch, roll, s, sy, sxz, lift, side, fwd, sz) -- fgait2
end

-- is the follower's box on screen? (vp row-major 4x4)
function M.onScreen(vp, x, y, z, r)
  if not vp then return true end
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw < -r then return false end
  local w = max(0.01, cw)
  local m = 1 + r / w * 2
  return abs(cx / w) <= m and abs(cy / w) <= m
end

local smoke
local function smokeImage()
  if smoke ~= nil then return smoke or nil end
  local ok, img = pcall(function()
    local W = 32
    local id = love.image.newImageData(W, W)
    id:mapPixel(function(x, y)
      local dx, dy = (x + 0.5) / W * 2 - 1, (y + 0.5) / W * 2 - 1
      local d = sqrt(dx * dx + dy * dy)
      local a = max(0, 1 - d)
      a = a * a
      return 1, 1, 1, a
    end)
    return love.graphics.newImage(id)
  end)
  smoke = ok and img or false
  return smoke or nil
end
M.smokeImage = smokeImage

-- billboards (smoke puffs, the ball flash) through the field's shader-free path: a 2D quad at the projected point
local function billboard(vp, x, y, z, size, r, g, b, a, add)
  local img = smokeImage()
  if not img then return end
  local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
  local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
  local cw = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
  if cw <= 0.05 then return end
  local G = love.graphics
  local cv = G.getCanvas()
  local W, H
  if cv and cv.getDimensions then W, H = cv:getDimensions() else W, H = G.getDimensions() end
  local sx, sy = (cx / cw * 0.5 + 0.5) * W, (0.5 - cy / cw * 0.5) * H
  local px = abs(vp[6]) * size / cw * 0.5 * H
  if M.NEAR_FADE2 then -- flick2: the near-camera fade (render/Ps35Draw.nearFade, CPLUS-FLICKER-1): a puff/glow the chase camera rides into grows to a screen-filling quad for one frame, then is behind it - fade it out instead of popping
    local okN, PD = pcall(require, "src.colosseum.render.Ps35Draw")
    local nf = okN and PD.nearFade and PD.nearFade(px * 2, H) or 1
    if nf <= 0 then return end
    a = a * nf
  end -- flick2
  G.setBlendMode(add and "add" or "alpha")
  G.setColor(r, g, b, a)
  G.draw(img, sx, sy, 0, px * 2 / img:getWidth(), px * 2 / img:getHeight(), img:getWidth() / 2, img:getHeight() / 2)
end

M.billboard = billboard
M.NEAR_FADE2 = true -- flick2: billboard() fades quads that grow past half the view (false = the old pop)

-- draw one follower (inside the field's 3D pass)
function M.drawFollower(f, fo, vp, view, opts)
  local b = fo.body
  if not (b and b.actor and fo.x) then return end
  local a = b.actor
  local G = love.graphics
  local h = (b.rig.height or 8) * (b.scale or 1)
  if not M.onScreen(vp, fo.x, fo.y + h * 0.5, fo.z, h + 6) then M.stats.culled = M.stats.culled + 1; return end
  local W = M.worldOf(fo)
  a.x, a.y, a.z, a.facing, a.height = fo.x, fo.y, fo.z, fo.facing or 0, h
  a.world = function() return W end
  local far = false
  do local c = f.camTarget; if c then far = (fo.x - c[1]) ^ 2 + (fo.z - c[3]) ^ 2 > M.LOD_FAR * M.LOD_FAR end end
  local sk = a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  if sk and b.gait and not far and fo.visible and not (b.clipWalk and b.clipWalk.on) then sk.follow1 = b.gait end -- follow5: a clip walk is the clip alone
  G.setColor(1, 1, 1, 1)
  local ok, err
  local rc = b.recolour
  if b.shadow then rc = M.SHADOW_RC end -- a Shadow's dark violet cast on every part (Shiny1Look's GPU recolour)
  if rc then
    ok, err = pcall(function() return require("src.colosseum.battle.Shiny1Look").with(a.m.mesh, rc, a.draw, a, vp, view, opts) end)
  else
    ok, err = pcall(a.draw, a, vp, view, opts)
  end
  if sk then sk.follow1 = nil end
  a.world = nil
  G.setColor(1, 1, 1, 1)
  if not ok then M.stats.errors = M.stats.errors + 1; M.lastError = tostring(err) end
  M.stats.draws = M.stats.draws + 1
  -- 2D effects over the 3D (depth not tested: small, short)
  local okFx, errFx = pcall(M.drawFx, f, fo, vp, h)
  if not okFx then M.fxError = tostring(errFx) end
end

-- fgait3 (seen in the app: WES, RUI and the townsfolk cast shadows, the follower none): the shown followers as shadow casters
-- for render/gfx/Gfx.casters - the body in its walking pose, no effects. M.SHADOWS = false: none, as before
M.SHADOWS = true
local function casterDraw(c, vp, view, opts)
  local fo = c.fo
  local b = fo.body
  if not (b and b.actor and fo.x) then return end
  local a, W = b.actor, M.worldOf(fo)
  local sk = a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  a.world = function() return W end
  if sk and b.gait and not (b.clipWalk and b.clipWalk.on) then sk.follow1 = b.gait end
  local ok, err = pcall(a.draw, a, vp, view, opts)
  if sk then sk.follow1 = nil end
  a.world = nil
  if not ok then M.lastError = "shadow: " .. tostring(err) end
end
local function castOne(fo, add)
  local b = fo and fo.body
  if not (b and b.actor and b.actor.m and fo.visible and fo.x) then return end
  local c = fo.caster
  if not c then c = { fo = fo, draw = casterDraw }; fo.caster = c end
  c.x, c.y, c.z, c.m = fo.x, fo.y, fo.z, b.actor.m
  c.radius = max(2, min(9, 0.35 * max(b.rig.width or 4, min(b.rig.length or 4, 2 * (b.rig.width or 4))) * (b.scale or 1)))
  add(c)
end
function M.shadowCasters(f, add)
  if not M.SHADOWS then return end
  local st = M.state
  if st and st.f == f then castOne(st.fo, add) end
  local Net = package.loaded["src.colosseum.follow.FollowNet"]
  if Net and Net.models == f.models then for _, e in pairs(Net.ghosts) do castOne(e.fo, add) end end
end

function M.drawFx(f, fo, vp, h)
  local G = love.graphics
  local b = fo.body
  G.push("all")
  G.setDepthMode("always", false)
  G.setShader()
  G.origin()
  if b.shadow and fo.visible then
    local t = (love.timer and love.timer.getTime() or 0)
    for i = 1, 5 do
      local k = (t * 0.45 + i / 5) % 1
      local ang = i * 2.4 + t * 0.6
      local rr = h * 0.35
      billboard(vp, fo.x + cos(ang) * rr, fo.y + h * (0.15 + k * 0.9), fo.z + sin(ang) * rr, h * (0.45 + 0.35 * k), 0.2, 0.04, 0.28, 0.7 * (1 - k), false)
    end
  end
  if fo.flash and fo.flash > 0 then
    local k = 1 - fo.flash / M.FLASH
    billboard(vp, fo.x, fo.y + h * 0.5, fo.z, h * (0.6 + 1.2 * k), 1, 0.95, 0.85, 0.9 * (1 - k), true)
    billboard(vp, fo.x, fo.y + h * 0.5, fo.z, h * (0.3 + 0.5 * k), 1, 0.35, 0.3, 0.7 * (1 - k), true)
  end
  G.pop()
end

-- ---- FOLLOW r2: free ground (a follower put down after a warp / a room change / a level change never stands inside a
-- prop): the spot, else rings round it, else Wes's heels; a spot is free when a body of the follower's radius stands
-- there on the room's collision (field/Partner44.standAt: walls, prop colliders, a walkable floor) near the wanted height
M.FREE_RINGS = { 6, 12, 18, 26 }
function M.freeSpot(f, x, z, yRef, r, h, wx, wz)
  local okP, P44 = pcall(require, "src.colosseum.field.Partner44")
  if not (okP and P44.standAt and f.coll) then return x, z, floorFor(f, x, z, yRef), "no collision" end
  r, h = max(2, min(r or 4, 10)), h or 10
  local function ok(px, pz)
    local okS, fy = pcall(P44.standAt, f, px, yRef, pz, r, h)
    if okS and fy and abs(fy - yRef) <= 10 then return fy end
    return nil
  end
  local fy = ok(x, z)
  if fy then return x, z, fy, "spot" end
  for _, rad in ipairs(M.FREE_RINGS) do
    for k = 0, 7 do
      local a = k * pi / 4
      local px, pz = x + cos(a) * rad, z + sin(a) * rad
      fy = ok(px, pz)
      if fy then M.stats.nudges = (M.stats.nudges or 0) + 1; return px, pz, fy, "ring" end
    end
  end
  if wx then
    fy = ok(wx, wz)
    if fy then return wx, wz, fy, "heels" end
  end
  return x, z, floorFor(f, x, z, yRef), "none"
end
function M.radiusOf(body) return body and body.rig and 0.35 * max(body.rig.length or 4, body.rig.width or 4) * (body.scale or 1) or 4 end

-- FOLLOW r2: the SURF mount (hm/HmSurf's POKeMON under Wes) swims: the gait in its water mode (follow/FollowWild)
function M.surfMount(f, dt)
  local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]
  local s = HS and HS.state
  if not (s and s.f == f and s.actor) then M.mount = nil; return end
  local mt = M.mount
  if not mt or mt.actor ~= s.actor then
    local W = require("src.colosseum.follow.FollowWild")
    local h = s.member and W.attach(s.actor, s.member.species, "swim")
    mt = { actor = s.actor, h = h }
    M.mount = mt
    M.stats.mounts = (M.stats.mounts or 0) + 1
  end
  if mt.h then require("src.colosseum.follow.FollowWild").step(mt.actor, mt.h, "swim", f.speed or 0, dt) end
end

-- ---- the player's follower ---------------------------------------------------------------------------
-- why it is hidden right now (nil = shown); swim mode for water
function M.hiddenWhy(f, body, member)
  if f.battle or f._battle then return "battle" end
  if f.playerHidden then return "wes hidden" end
  if f.editing then return "editor" end
  if f._ev34 then return "event" end
  local ev = f.events
  if ev and (ev.phase or ev.black67) then return "fade" end
  local cut = f.scripts and f.scripts.cut
  if cut and cut.locked then return "scene" end
  do local SC = package.loaded["src.colosseum.plus.scene.SceneCam"]; if SC and SC.holds then local ok, h = pcall(SC.holds, f); if ok and h then return "scene camera" end end end
  do local RP = package.loaded["src.colosseum.plus.road.RoadPatch"]; local st = RP and RP.state; if st and st.f == f and st.mode == "ride" then return "bike" end end
  local mode = "land"
  do
    local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]
    if HS and HS.surfing and HS.surfing(f) then
      if HS.state and HS.state.member == member then return "carrying wes" end
      if body and body.swims then mode = "surf"
      elseif body and (body.code == "w" or body.code == "h") then mode = "land"
      else return "surf" end
    end
    local HU = package.loaded["src.colosseum.plus.hm.HmUnderwater"]
    if HU and HU.isUnder and HU.isUnder(f) then
      if body and (body.swims or body.code == "f") then mode = "dive" else return "dive" end
    end
  end
  return nil, mode
end

function M.reset() M.state = nil end

-- harvfollow1: THE FOLLOWER LENT OUT (plus/outpost/OutpostThrow: the POKeMON to throw is the one already walking behind Wes, so
-- it goes and works itself): while lent, OutpostThrow moves and animates it; it is still drawn (body, shadow, flash) here, once.
-- Anything that hides it, a room change, a new lead or followers switched off ends the loan at once.
M.LEND_IDLE = 1 -- s without a tick of the borrower: back to Wes
function M.same(a, b) -- the same party member? (the same table, or the same POKeMON read again from the save)
  return a ~= nil and b ~= nil and (a == b or ((a.pid or 0) ~= 0 and M.keyOf(a) == M.keyOf(b)))
end
function M.lend(f, o) -- -> the follower when o.member is the one out behind Wes now
  local st = M.state
  local fo = st and st.f == f and st.rec == f.rec and not st.pending and st.fo
  if not (fo and M.enabled() and fo.visible and fo.x and fo.body) then return nil end
  if not (M.same(o.member, M.lead(partyOf(f))) and st.key == M.keyOf(o.member)) then return nil end
  st.lent, st.lentIdle = o, 0
  return fo
end
function M.holds(f, o) -- the borrower's tick: still lent?
  local st = M.state
  if not (st and st.f == f and st.lent == o) then return false end
  st.lentIdle = 0
  return true
end
function M.attackPose(fo) -- the attack clip, its resting clip kept for the way back
  local b = fo.body
  local a = b and b.actor
  if not a then return end
  if not b.disc and not b.rest then b.rest = { a.clip, a.clipIx, a.role } end
  pcall(a.setRole, a, "attack")
  if not a.clip then M.restPose(fo) end
end
function M.restPose(fo)
  local b = fo and fo.body
  if not (b and b.rest) then return end
  b.actor.clip, b.actor.clipIx, b.actor.role, b.actor.frame = b.rest[1], b.rest[2], b.rest[3], 0
  b.rest = nil
end
function M.giveBack(st)
  if not (st and st.lent) then return end
  st.lent = nil
  local fo = st.fo
  M.restPose(fo)
  fo.trail = fo.x and { { fo.x, fo.z, fo.y } } or {} -- (it walks on from where it is)
end

-- per frame (Field:update's hook line)
function M.tick(f, dt)
  local t0 = os.clock()
  M.tickInner(f, dt)
  M.cost.tick = M.cost.tick * 0.95 + (os.clock() - t0) * 1000 * 0.05
end
function M.tickInner(f, dt)
  if not (f and f.player) then return end
  pcall(M.install)
  do local okN, Net = pcall(require, "src.colosseum.follow.FollowNet"); if okN then local ok, e = pcall(Net.tick, f, dt); if not ok then M.netError = tostring(e) end end end
  pcall(M.surfMount, f, dt)
  do local okL, Load = pcall(require, "src.colosseum.follow.FollowLoad"); if okL then pcall(Load.tick, f) end end -- FOLLOW r2: background model loads
  local st = M.state
  if not M.enabled() then
    if st and st.fo then M.giveBack(st); st.fo.visible = false end -- harvfollow1: + giveBack
    return
  end
  if not st or st.f ~= f then
    st = { f = f, fo = { trail = {} } }
    M.state = st
  end
  local p = f.player
  local fo = st.fo
  -- a room load released the meshes: rebuild, behind Wes
  if st.rec ~= f.rec or st.models ~= f.models then
    M.giveBack(st) -- harvfollow1
    if st.rec then M.stats.rooms = M.stats.rooms + 1 end
    st.rec, st.models = f.rec, f.models
    st.key, fo.body = nil, nil
    fo.trail = {}
    fo.x = nil
    st.enterFlash = true
  end
  local party = partyOf(f)
  local m = M.lead(party)
  local key = M.keyOf(m)
  -- FOLLOW r2: a new lead's model loads in the background (follow/FollowLoad: the thread inflates / decodes, one main-
  -- thread step a frame); the old follower stays out until the new one is ready, then they swap with the flash
  local Load = require("src.colosseum.follow.FollowLoad")
  if key ~= st.key then
    M.giveBack(st) -- harvfollow1
    st.key = key
    st.pending, st.pendingT = m, 0
    if not m then fo.body = nil end
  end
  if st.pending then
    local rec = M.recFor(f, st.pending)
    st.pendingT = (st.pendingT or 0) + dt
    local ready = not rec or Load.ready(f, rec) or M.SYNC_LOAD or st.pendingT > M.LOAD_CAP
    if rec and not ready then Load.request(f, rec) end
    if ready then
      local m2 = st.pending
      st.pending = nil
      if fo.body and fo.visible then
        M.stats.swaps = M.stats.swaps + 1
        fo.flash = M.FLASH
        M.stats.flashes = M.stats.flashes + 1
      end
      fo.body = nil
      local tb = os.clock()
      local okB, body, why = pcall(M.build, f, m2)
      M.cost.build = (os.clock() - tb) * 1000
      if okB and body then fo.body = body; st.why = nil
      else st.why = tostring(okB and why or body); M.lastError = st.why end
      fo.appear = 0
      pcall(function() require("src.colosseum.follow.FollowNet").mine(fo.body) end)
    end
  end
  if not fo.body then fo.visible = false; return end
  local why, mode = M.hiddenWhy(f, fo.body, m)
  if not why then -- harvfollow1: this very POKeMON is out by a throw (its model was not in yet, a new lead...): never two of it
    local Th = package.loaded["src.colosseum.plus.outpost.OutpostThrow"]
    if Th and Th.hasOut and Th.hasOut(fo.body.member or m, dt) then why = "thrown" end
  end
  local rui = f.partner and f.scripts and f.scripts.cut and f.scripts.cut.partnerShown and f.scripts.cut:partnerShown()
  local gap = M.gapFor(fo.body, rui)
  if why then
    M.giveBack(st) -- harvfollow1
    if fo.visible and fo.x and why ~= "battle" and why ~= "fade" and why ~= "scene" and why ~= "scene camera" then
      -- back into its ball: the flash where it stood
      fo.flash = M.FLASH
      fo.gone = { fo.x, fo.y, fo.z, (fo.body.rig.height or 8) * (fo.body.scale or 1) }
      M.stats.flashes = M.stats.flashes + 1
    end
    fo.visible = false
    st.hiddenWhy = why
    M.stats.hidden = M.stats.hidden + 1
    -- keep the trail going so it comes out in the right place
    M.trailPush(fo.trail, p.x, p.z, p.y)
    fo.x = nil
    if fo.flash then fo.flash = fo.flash - dt; if fo.flash <= 0 then fo.flash = nil end end
    pcall(function() require("src.colosseum.follow.FollowNet").mineHidden(true) end)
    return
  end
  st.hiddenWhy = nil
  pcall(function() require("src.colosseum.follow.FollowNet").mineHidden(false) end)
  fo.mode = mode
  if not fo.visible then
    fo.visible = true
    fo.gone = nil
    fo.appear = 0
    fo.flash = M.FLASH
    M.stats.flashes = M.stats.flashes + 1
    if not fo.x then
      -- behind Wes where the room has floor near his height, else at his heels
      local r = math.rad(p.facing or 0)
      local bx, bz = p.x - sin(r) * gap, p.z - cos(r) * gap
      local by
      bx, bz, by, st.placed = M.freeSpot(f, bx, bz, p.y, M.radiusOf(fo.body), (fo.body.rig.height or 8) * (fo.body.scale or 1), p.x - sin(r) * 4, p.z - cos(r) * 4)
      fo.x, fo.z, fo.y, fo.facing = bx, bz, by, p.facing or 0
      fo.trail = {}
      table.insert(fo.trail, { bx, bz, by })
    end
  end
  local speed = (f.speed or 0)
  -- FOLLOW r2: LIFTS - Wes going up / down with no step across (a lift, a platform): a follower near him rides along;
  -- LADDERS / ledges - left on another level: after a moment it comes back out beside him (the ball flash), on free ground
  local vy = st.lastPY and (p.y - st.lastPY) / max(1e-3, dt) or 0
  local hx = st.lastPX and sqrt((p.x - st.lastPX) ^ 2 + (p.z - st.lastPZ) ^ 2) / max(1e-3, dt) or 0
  st.lastPX, st.lastPY, st.lastPZ = p.x, p.y, p.z
  st.vy = vy
  if st.lent then -- harvfollow1: OutpostThrow moves it
    st.lentIdle = (st.lentIdle or 0) + dt
    if st.lentIdle > M.LEND_IDLE then M.giveBack(st)
    else
      fo.appear = min(1, (fo.appear or 1) + dt / 0.3)
      if fo.flash then fo.flash = fo.flash - dt; if fo.flash <= 0 then fo.flash = nil end end
      return
    end
  end
  local liftR = M.gapFor(fo.body, rui) + M.LIFT_R
  local riding = abs(vy) > M.LIFT_VY and hx < 12 and fo.x and (fo.x - p.x) ^ 2 + (fo.z - p.z) ^ 2 < liftR * liftR
  if riding then
    fo.y = fo.y + vy * dt
    st.rides = true
    M.stats.rides = (M.stats.rides or 0) + 1
    M.animate(fo, dt, 0)
    return
  end
  st.rides = nil
  local moved = M.stepFollower(f, fo, p.x, p.y, p.z, p.facing, gap, dt, speed)
  -- (left below / above: its path goes where its floor does not, or it has come to a stop while Wes is on another level)
  if fo.mode == "land" and abs((fo.y or p.y) - p.y) > M.LEVEL_GAP then
    st.levelT = (st.levelT or 0) + dt
    if st.levelT > M.LEVEL_WAIT and abs(vy) < 2 then
      fo.flash, fo.gone = M.FLASH, { fo.x, fo.y, fo.z, (fo.body.rig.height or 8) * (fo.body.scale or 1) }
      local r = math.rad(p.facing or 0)
      local nx, nz, ny = M.freeSpot(f, p.x - sin(r) * gap, p.z - cos(r) * gap, p.y, M.radiusOf(fo.body), (fo.body.rig.height or 8) * (fo.body.scale or 1), p.x, p.z)
      fo.x, fo.z, fo.y = nx, nz, ny
      fo.trail = { { nx, nz, ny } }
      fo.appear = 0
      st.levelT = 0
      M.stats.levelHops = (M.stats.levelHops or 0) + 1
      M.stats.flashes = M.stats.flashes + 1
    end
  else st.levelT = 0 end
  if fo.mode == "surf" then -- on the water where Wes rides (hm/HmSurf seats him RIDE_Y over his floor)
    local HS = package.loaded["src.colosseum.plus.hm.HmSurf"]
    local okR, RM = pcall(require, "src.colosseum.plus.water.ReflectMap1") -- water2: the drawn water's own height (it hung RIDE_Y over it, on the water like on a floor)
    local wy = okR and f.rec and f.rec.plusRoom and RM.levelAt(f, fo.x, fo.z, 0) or nil
    if wy then fo.y = wy else fo.y = math.max(floorFor(f, fo.x, fo.z, p.y), p.y + (HS and HS.RIDE_Y or 5)) end -- never under the bank
  end
  if fo.mode == "dive" then fo.y = max(fo.y, p.y) end
  fo.appear = min(1, (fo.appear or 1) + dt / 0.3)
  if fo.flash then fo.flash = fo.flash - dt; if fo.flash <= 0 then fo.flash = nil end end
  M.animate(fo, dt, moved)
end

-- per draw (the field's 3D pass hook lines); the cost (ms, smoothed) in M.cost
local function clock() return love and love.timer and love.timer.getTime() or os.clock() end
function M.draw3d(f, vp, view, opts)
  local t0 = clock()
  M.draw3dInner(f, vp, view, opts)
  M.cost.draw = M.cost.draw * 0.95 + (clock() - t0) * 1000 * 0.05
end
function M.draw3dInner(f, vp, view, opts)
  local st = M.state
  if st and st.f == f and st.fo.body and (st.fo.visible or st.fo.flash) then
    if st.fo.visible then M.drawFollower(f, st.fo, vp, view, opts)
    elseif st.fo.flash and st.fo.gone then
      -- the flash where it went back into its ball
      local g, fo = st.fo.gone, st.fo
      local G = love.graphics
      G.push("all")
      G.setDepthMode("always", false)
      G.setShader()
      G.origin()
      local k = 1 - fo.flash / M.FLASH
      M.billboard(vp, g[1], g[2] + g[4] * 0.5, g[3], g[4] * (1.2 - 0.9 * k), 1, 0.95, 0.85, 0.9 * (1 - k), true)
      M.billboard(vp, g[1], g[2] + g[4] * 0.5, g[3], g[4] * (0.6 - 0.4 * k), 1, 0.35, 0.3, 0.7 * (1 - k), true)
      G.pop()
    end
  end
  local okN, Net = pcall(require, "src.colosseum.follow.FollowNet")
  if okN then pcall(Net.draw3d, f, vp, view, opts) end
end

-- ---- talk ------------------------------------------------------------------------------------------
M.LINES = {
  shadow = { "{mon} stares straight ahead. A cold, dark aura hangs around it...", "{mon}'s heart is closed. It doesn't react at all." },
  tired = { "{mon} looks tired... It needs some rest.", "{mon} is trudging along, worn out." },
  love = { "{mon} is beaming at you! It would follow you anywhere.", "{mon} nuzzles up to you happily!",
    "{mon} looks up at you with total trust." },
  happy = { "{mon} is happy, keeping pace beside you.", "{mon} is in a great mood!", "{mon} hums along cheerfully." },
  ok = { "{mon} looks at you, then sniffs the air.", "{mon} is keeping up with you.", "{mon} seems curious about this place." },
  cold = { "{mon} keeps its distance... It doesn't quite trust you yet.", "{mon} glances at you, then looks away." },
  swim = { "{mon} is swimming happily alongside you!" },
}
-- pure: the mood key for a member
function M.moodOf(m, mode)
  if not m then return "ok" end
  if m.shadow and m.shadow ~= 0 then return "shadow" end
  if m.hp and m.max and m.max > 0 and m.hp / m.max < 0.25 then return "tired" end
  if mode == "surf" or mode == "dive" then return "swim" end
  local fr = m.friendship or 70
  if fr >= 220 then return "love" elseif fr >= 150 then return "happy" elseif fr >= 70 then return "ok" end
  return "cold"
end

function M.facingFollower(f)
  local st = M.state
  local fo = st and st.f == f and st.fo
  local p = f.player
  if not (fo and fo.visible and fo.x and p) or st.lent then return nil end -- harvfollow1: A does not talk to it at its work
  local dx, dz = fo.x - p.x, fo.z - p.z
  local d = sqrt(dx * dx + dz * dz)
  local reach = M.TALK_REACH + 0.5 * max(fo.body.rig.length or 4, fo.body.rig.width or 4) * (fo.body.scale or 1)
  if d > reach or abs((fo.y or 0) - p.y) > 14 then return nil end
  if abs(angDiff(p.facing or 0, math.deg(atan2(dx, dz)))) > 60 then return nil end
  return fo
end

-- FOLLOW r2: for PLUSUX's prompt registry (plus/ux/ObjectPrompts.aTarget, the green A): the follower A would talk to
-- now, as that registry's entry shape ({ kind, ref }) - nil when A would not reach it. The registry draws the prompt.
function M.uxTarget(f)
  local ok, fo = pcall(M.facingFollower, f)
  if ok and fo then return { kind = "other", ref = fo, follower = true } end
  return nil
end

function M.talk(f)
  local fo = M.facingFollower(f)
  if not fo then return false end
  local m = fo.body.member
  local key = M.moodOf(m, fo.mode)
  local list = M.LINES[key] or M.LINES.ok
  M.talkN = (M.talkN or 0) + 1
  local line = list[(M.talkN - 1) % #list + 1]
  local name = (m and m.name) or "It"
  name = tostring(name):gsub("[%z\1-\31]", "")
  local okP, pages = pcall(function() return require("src.colosseum.plus.PlusScript").pages({ line }, { mon = name }) end)
  if not okP then return false end
  f.events.box = { pages = pages, page = 1, shown = 0, plus = true }
  local p = f.player
  fo.facing = math.deg(atan2(p.x - fo.x, p.z - fo.z))
  fo.still = 0
  if key ~= "shadow" and key ~= "tired" and key ~= "cold" then fo.hop = 0.45 end
  M.stats.talks = M.stats.talks + 1
  M.lastTalk = { mood = key, line = line }
  pcall(function() require("src.colosseum.ColosseumAudio").play(0x2A, f.cache) end)
  return true
end

-- pt_h2 (PLAYTEST-H2B, played: I2's old pump room - A at PUMP THREE's firebox / at ILKA with ESPEON beside Wes read
-- "ESPEON looks at you, then sniffs the air." and the pump never asked): the follower's A hook is the outermost pressA
-- wrap, so it took A before + obstacles, A-only looks and props, while the green A prompt (plus/ux/ObjectPrompts.aTarget,
-- which walks PlusField's own A order with the follower LAST) showed on the pump. Now the hook asks that same order first:
-- any other target there -> A goes on to it. M.OTHER_FIRST = false: the old order.
M.OTHER_FIRST = true -- pt_h2
function M.otherATarget(f) -- pt_h2
  if not M.OTHER_FIRST then return false end
  local OP = package.loaded["src.colosseum.plus.ux.ObjectPrompts"]
  local st = OP and OP.aTarget and OP.state
  if not (st and st.f == f and st.session) then return false end
  local ok, tg = pcall(OP.aTarget, st.session, f, st.entries)
  if ok and tg and not tg.follower then M.stats.yielded = (M.stats.yielded or 0) + 1; return true end
  return false
end

-- ---- install (once): the palette wrap, A on the follower --------------------------------------------
function M.install()
  if M.installed then return end
  M.installed = true
  Gait.install()
  local okE, E = pcall(require, "src.colosseum.field.FieldEvents")
  if okE and E and not E._follow1 then
    E._follow1 = true
    local oPress = E.pressA
    E.pressA = function(self, ...)
      if not (self.phase or self.box or self.choiceBox) then
        local cut = self.f and self.f.scripts and self.f.scripts.cut
        if not (cut and cut.locked) and not self:facingNpc() and not (M.otherATarget and M.otherATarget(self.f)) then -- pt_h2: a + object / look / obstacle in front comes first
          local ok, took = pcall(M.talk, self.f)
          if ok and took then return true end
        end
      end
      return oPress(self, ...)
    end
  end
  pcall(function() require("src.colosseum.follow.FollowNet").install() end)
end

return M
