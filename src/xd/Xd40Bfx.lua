-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 40 (XD BATTLE-FX r2, -- xd40b): the snag, the HUD and the battle stage against Dolphin (kit
-- scratch_claude/xd/bfx2: battle 224 NAPS by the battle-id swap, frames sn9 = the snag, b224i = the spot scene).
-- Installed by Xd17Battle.install (one tagged line). XD battles only (app.xd17); Colosseum's paths untouched.
--
-- 1. THE STAGE TURNED: the port's battle runs along z (the player at +z, the foe at -z); XD's runs along the game's x
--    (Xd39Krane's mapping, checked on Dolphin's command view: port x = game z, port z = -game x). The stage model was
--    drawn in the game's own axes, so the battlers stood on it turned by 90 degrees (Dolphin: the HQ LAB building behind
--    the foe; the port: trees there, the lab off to one side). The stage (and everything its draw draws: StageAnim's
--    moving parts and small sets) is drawn turned by M.STAGE_YAW about y.
-- 2. THE SNAG's HUD (Dolphin sn9): from the throw line to the end of the snag (the "Gotcha!" line) only the target's
--    HP box is up - the player's box, both ball rows and the turn box are hidden.
-- 3. THE SNAG's STEPS: each step's sequence ends when the next step starts (the land step's x164 burst kept drawing
--    over the shakes: "a glowing burst instead of a plain ball shaking").
-- 4. THE TUTORIAL SNAG (battle 224, Xd39Krane): Dolphin's first snag is caught at once. RECONSTRUCTED: forced caught
--    for battle 224 (the game's rule for it is not traced; every Dolphin run of sn9 caught it with full HP).

local M = { ON = true, stats = { stageTurns = 0, snagHud = 0, ended = 0, forced = 0 } }
M.STAGE_YAW = math.pi / 2 -- port = RotY(+90) x game (Xd39Krane: port x = game z, port z = -game x)
do local e = os.getenv and os.getenv("XD40YAW"); if e and tonumber(e) then M.STAGE_YAW = math.rad(tonumber(e)) end end -- kit A/B only
M.FORCE_BATTLES = { [224] = true }

-- (pure) the row-major 4 x 4 turn about y: port = R x game
function M.rotY(t)
  local c, s = math.cos(t), math.sin(t)
  if math.abs(c) < 1e-9 then c = 0 end
  if math.abs(s) < 1e-9 then s = 0 end
  return { c, 0, s, 0, 0, 1, 0, 0, -s, 0, c, 0, 0, 0, 0, 1 }
end

-- (pure) a 4 x 4 row-major product
function M.mul(a, b)
  local o = {}
  for r = 0, 3 do for c = 0, 3 do
    local s = 0
    for k = 0, 3 do s = s + a[r * 4 + k + 1] * b[k * 4 + c + 1] end
    o[r * 4 + c + 1] = s
  end end
  return o
end

-- the stage's draw, turned (re-wrapped when StageAnim / anyone else replaced it)
function M.turnStage(self)
  local st = self and self.stage
  if not (M.ON and st and self.xd17) or M.STAGE_YAW == 0 then return end
  if st.draw40 and st.draw == st.draw40 then return end
  local inner = st.draw
  local R = M.rotY(M.STAGE_YAW)
  local app = self
  st.draw40 = function(me, vp, opts, ...)
    local o = opts
    if opts and opts.view then
      o = {}
      for k, v in pairs(opts) do o[k] = v end
      o.view = M.mul(opts.view, R)
    end
    -- 5. the stage's colour (a sequence's type-4 kind-0 target-1 list: the snag's 58 / 128, 0x801D87B0) on the stage's
    -- own materials: MoveFx1 sets it as the draw colour, which the graphics settings' shaders do not read
    local tint = M.STAGE_TINT and M.stageTint(app) or nil
    if not tint then return inner(me, M.mul(vp, R), o, ...) end
    local saved = {}
    local savedG = M.TINT_VTX66 and {} or nil -- xdcatch6
    local plist = M.TINT_VTX66 and M.tintParts66(app, me) or (me.parts or {}) -- xdcatch6: + the stage's small sets (the sky)
    for i, p in ipairs(plist) do
      local d = p.diffuse
      if d then saved[i] = d; p.diffuse = { d[1] * tint[1], d[2] * tint[2], d[3] * tint[3], d[4] }
        if savedG then local g = M.tintVtx66(p, d, tint); if g then savedG[i] = g end end -- xdcatch6
      end
    end
    local ok, r = pcall(inner, me, M.mul(vp, R), o, ...)
    for i, p in ipairs(plist) do if saved[i] then p.diffuse = saved[i] end end
    if savedG then for i, g in pairs(savedG) do local p = plist[i]; p.gxDiffuse, p._gxPlain = g[1], g[2] end end -- xdcatch6
    M.stats.tinted = (M.stats.tinted or 0) + 1
    if not ok then error(r, 0) end
    return r
  end
  st.draw = st.draw40
  M.stats.stageTurns = M.stats.stageTurns + 1
end

-- 6. THE SNAG's CAMERA RATE (MEASURED, Dolphin sn9 against the port's logged camera frames): the snag sequences' camera
--    animations run at ONE frame a tick in the game (the attack's 162 frames: Michael's close-up at +5, the ball forming
--    +35..+65, the arm +75, the hand out +115, the flight to the target ~+165) - the port played every XD camera
--    animation at 0.5 a tick (Xd17Battle.ANIM_RATE 30, round 17's RECONSTRUCTED rate), so the throw's shots came twice as
--    slow and the wide shot cut in for the ball's flight. The THROWER's step (attack) is waited to its camera's end (the
--    port waited its motion row's last word, 600 half ticks: about 5 s against Dolphin's ~2.9 s). Snag steps only
--    (other XD sequences unchanged: not measured yet).
M.SNAG_CAM_RATE = 60
M.RATE17 = require("src.xd.Xd17Battle").RATE17 -- xd40b17: sn9's dumped frames are 2 ticks (Xd17Battle.RATE17): the snag's camera is 30 frames a second like every XD sequence camera, its records whole ticks (no halving), its path / scene clips 0.5 a tick, the thrower's clip at the actor rate
if M.RATE17 then M.SNAG_CAM_RATE = 30 end -- xd40b17
function M.stepTiming(self, e, s)
  if not (M.ON and s and s.def) then return end
  local nm = tostring(s.def.name or "")
  if not nm:find("^wzx_snatch_") then return end
  s.camRate40 = M.SNAG_CAM_RATE
  pcall(M.halfTimes, s) -- xd40b6
  -- Dolphin sn9 +175..+185: the POKeMON turns into the light as the snatch starts and is gone from the land on
  if e.step == "snatched" and e.mon and self.actors and self.actors[e.mon] then self.actors[e.mon].hidden = true; M.stats.snatchHide = (M.stats.snatchHide or 0) + 1 end
  if e.step == "attack" then
    local D = require("src.xd.Xd17Battle").camDoc(self.f)
    local h = D and D.seqs and D.seqs[s.id]
    local fr = h and h.cam and h.cam.frames
    if fr and fr > 0 then fr = fr * 60 / M.SNAG_CAM_RATE; s.waitLen = math.min(s.waitLen or s.len or fr, fr); M.stats.attackWait = s.waitLen end -- xd40b17: the camera's end in ticks
  end
end

-- 13. (round 6, -- xd40b6) THE RECORDS' TIME UNIT ON THE SNAG STEPS: HALF TICKS (MEASURED, Dolphin sn9 vs the port's
--     log h9). The throw's ball path #6 (94 frames) has keys 0 / 152 (the release, aligned on the throw row's word) / 188:
--     2 time units a path frame. The flash #7 starts at the path's end (#6 key 188). Dolphin: the ball leaves the hand at
--     ~+115 and the flash fills the lens at ~+135 (frames 76 -> 94 of the path in ~20 ticks: ONE path frame a tick). The
--     port read the keys as ticks: the flight took 36 ticks, the flash came at +151 and the follow camera (162 frames at
--     one a tick) had stopped before the ball reached it. So a record time is half a tick, like the scene clips (one frame
--     a tick, xd40b3) whose keys span frames x 2. On the snag steps (camRate40): the record starts and the anchors' offsets
--     are halved (the motion-word starts are already ticks), the path clips run one frame a tick (s.pathRate40), the scene
--     models' spans are halved. Other XD sequences are NOT changed (not measured; likely the same unit).
M.HALF_TIMES = true
if M.RATE17 then M.HALF_TIMES = false end -- xd40b17: the path's 18 frames over ~20 dumped frames = 40 ticks = 0.5 a tick, keys in whole ticks (as Xd56Timing's move records)
function M.halfStarts(def, motionTimes)
  local byId, st = {}, {}
  for i, r in ipairs(def.recs) do
    local a = r.anchor ~= 0 and byId[r.anchor]
    local t
    if a then t = st[a] + (a.times[r.timing] or 0) * 0.5 else t = motionTimes and motionTimes[r.timing] or 0 end
    t = t - (r.times[r.align] or 0) * 0.5
    st[r] = t
    byId[r.id] = r
  end
  local out = {}
  for i, r in ipairs(def.recs) do out[i] = st[r] end
  return out
end
function M.halfTimes(s)
  if not (M.HALF_TIMES and s and s.def and not s.half40) then return end
  local W = require("src.colosseum.battle.fx.WzxWalk")
  s.starts = M.halfStarts(s.def, s.row and s.row.t)
  local len = 0
  for i, r in ipairs(s.def.recs) do local e = s.starts[i] + W.length(r) * 0.5; if e > len then len = e end end
  local mt = 0
  if s.row and s.row.t then for k = 0, 15 do local v = s.row.t[k] or 0; if v > mt then mt = v end end end
  s.len = math.max(len, mt)
  s.half40, s.pathRate40 = true, 1
  M.stats.halved = (M.stats.halved or 0) + 1
end

-- 7. THE SHOT UNDER EVENT 0x3A (after the spot look; Dolphin b224i f926-980): close on the POKeMON from the near side,
--    the POKeMON left of centre, its trainer just behind to the right, the stage behind them. RECONSTRUCTED framing (the
--    game's camera state after the look is not read): the target between the POKeMON and its trainer, the eye in front.
M.DARK_SHOT = { back = 30, up = 6, side = 8, lean = 0.2, atY = 7, fov = 40 }
M.DARK_SHOT = { dist = 21, dx = 0.59, dz = 0.81, up = 4, lean = 0.12, atY = 5, fov = 40 } -- xd40b5: tighter (Dolphin b224i f926-980: TEDDIURSA ~30 % of the height, NAPS just right behind it); RECONSTRUCTED
-- xd40b6: NAPS beside, not behind (Dolphin b224i f940..970: NAPS ~0.2 of the frame's width right of TEDDIURSA). The layout's
-- places are the game's own (Layout4.XD, FROM CODE: TEDDIURSA at 35, NAPS 24.5 units further, 10.9 aside), so the eye turns
-- instead: about 9 degrees further round the target, which puts NAPS ~7.5 units right of TEDDIURSA's line (sin 18 deg x 24.5).
M.DARK_SHOT.dx, M.DARK_SHOT.dz = 0.705, 0.709
-- xd40b6: and from further with a narrower lens (Dolphin: NAPS's figure about twice TEDDIURSA's, the lab building filling the
-- top of the frame - NAPS ~1.5x TEDDIURSA's distance from the eye; at 21 units he was ~2.2x): 45 units, fov 19 (TEDDIURSA's
-- size kept), the eye ~8 up (the horizon at ~0.3 of the frame). RECONSTRUCTED by eye.
M.DARK_SHOT.dist, M.DARK_SHOT.fov, M.DARK_SHOT.up = 45, 19, 8
-- (k6 at 45 / 19: NAPS ~2.5x TEDDIURSA's figure against Dolphin's ~1.9, TEDDIURSA a third larger -> between the two)
M.DARK_SHOT.dist, M.DARK_SHOT.fov, M.DARK_SHOT.up = 33, 30, 7
function M.darkShot(self)
  if not (M.ON and M.DARK_SHOT and self and self.xd17 and self.spot37) then return nil end
  local X17 = require("src.xd.Xd17Battle")
  if X17.seqCam(self) then return nil end
  local s = self.spot37
  local a = s and s.a
  if not a or self.srHud ~= false then return nil end
  local live = false
  for _, q in ipairs(self.fx1seqs or {}) do if q == s then live = true end end
  if not live then return nil end
  local side = (a.z or 0) < 0 and 2 or 1
  local tr = self.trainers and self.trainers[side]
  local mx, mz = a.x or 0, a.z or 0
  local tx, tz = tr and tr.x or mx, tr and tr.z or mz
  local C = M.DARK_SHOT
  local sg = mz < 0 and 1 or -1 -- toward the other side
  local ax, az = mx + (tx - mx) * C.lean, mz + (tz - mz) * C.lean
  M.stats.darkShots = (M.stats.darkShots or 0) + 1
  if C.dist then -- xd40b5: along the snatch shot's own line of sight (wzx_snatch_snatch's camera keys, a real game camera on the target: eye (16.4, 22.3) from it), closer
    return { mx + C.dx * C.dist * sg, C.up, mz + C.dz * C.dist * sg }, { ax, C.atY, az }, C.fov
  end
  return { mx + C.side * sg, C.up, mz + C.back * sg }, { ax, C.atY, az }, C.fov
end

-- 8. (round 3, -- xd40b3) THE THROW AT THE GAME's RATE (MEASURED, Dolphin sn9): the thrower's clip (reaction row 7 =
--    clip 63) and the attack's scene clips run one frame a tick like its camera (the port's step log: clip 63 at frame 81
--    when the 162-tick step ended - the hand out came after the camera had moved on). While the Snag Machine's panel
--    scene (the attack's 14-joint model, record 2) is up, the thrower is not drawn (Dolphin +35..+65: the panels and the
--    ball in the starburst, no arm). RECONSTRUCTED: the hide (the game's draw walk for it is not traced).
M.THROW_RATE = 2 -- x the port's actor rate
if M.RATE17 then M.THROW_RATE = 1 end -- xd40b17: clip 63 at the actor rate (0.5 a tick): sn9's "one frame a dumped frame" is 0.5 a tick
M.PANEL_HIDE = true
do local e = os.getenv and os.getenv("XD40NOHIDE"); if e then M.PANEL_HIDE = false end end -- kit A/B only (xd40b6)
-- 10. (round 5, -- xd40b5) THE BALL's FLIGHT: wzx_snatch_attack_*'s ball #10 rides the path scene #6 (the ball's flight,
--     keys 152 = the release .. 188) but its own keys span 2 ticks, so SeqPlayer1 showed it for 2 ticks and the hand's ball
--     (#12, joint 6, still: to the sequence's end) stayed in Michael's hand through the follow shot. RECONSTRUCTED rule
--     (0x801D91EC's attach word not traced): attach -1 = kept while what it rides lives; the hand ball goes when the riding
--     ball comes (one ball). Dolphin sn9 +118..+150: the ball flies at the following camera.
M.RIDE_KEEP = true
-- 11. (round 5) the particles riding the same path (the white flash / comet #9: anchor 6, flags bit 0) - SeqPlayer1 placed
--     them on the thrower's joint (a flash round Michael); now on the path's moving joint, the same point the ball rides
--     (SeqPlayer1.update's path rule: the clip at 0.5 a tick, placed and turned with the battler).
M.PATH_RIDE = true
-- 12. (round 5) THE CIPHER ARMOUR (NAPS / the peons, pkx_agent3_m_0101 parts 1 / 4 / 5 / 7: grey in the port, white in
--     Dolphin b224i / sn9): those materials hold ONLY a REFLECTION TObj, and its colour op is BLEND (3, MEASURED on the
--     parts: CmdlMesh colormap40). HsdScene draws an env-only material's map as its base, sphere-mapped, MODULATED with the
--     material colour - the reflection map's mid grey became the armour's colour. GX's BLEND = lerp(the lit material
--     colour, the reflection texel, the TObj's blending): the part is drawn white (its material colour) with the map as
--     its environment layer through CmdlMesh's own BLEND path (mix 0.5). RECONSTRUCTED: the blending (TObjDesc +0x44) is not
--     in the cache; 0.5 is the shader's fixed BLEND. XD battles' trainer models only.
M.ARMOUR40 = true
-- the rule on one part (CmdlMesh.partRule40: every XD model as it loads - the kidnapping scene's peons too)
function M.armourPart(p)
  if M.ARMOUR40 and p and p.sphere == 1 and p.colormap40 == 3 and p.image and not p.env then
    p.env, p.envOp, p.image, p.sphere = p.image, 3, nil, 0
    M.stats.armour = (M.stats.armour or 0) + 1
    return true
  end
  return false
end
function M.armour(a)
  local mesh = a and a.m and a.m.mesh
  if not mesh or mesh.armour40 then return end
  mesh.armour40 = true
  for _, p in ipairs(mesh.parts or {}) do
    if p.sphere == 1 and p.colormap40 == 3 and p.image and not p.env then
      p.env, p.envOp, p.image, p.sphere = p.image, 3, nil, 0
      M.stats.armour = (M.stats.armour or 0) + 1
    end
  end
end
function M.pathPoint(app, s, pth, anchorFn)
  local p = pth.path
  local m = p and p.m
  if not m then return nil end
  local clock = (app.t - s.t0) * 60
  local fr = math.max(0, math.min(p.frames, math.floor((clock - pth.t0) * (s.pathRate40 or 0.5)))) -- xd40b6
  local o = fr * 12
  if not m[o + 12] then return nil end
  local px, py, pz = anchorFn(app, s, pth.r)
  local yaw = math.rad(s.a.facing or 0)
  local c, sn = math.cos(yaw), math.sin(yaw)
  local lx, ly, lz = m[o + 4], m[o + 8], m[o + 12]
  return px + c * lx + sn * lz, py + ly, pz - sn * lx + c * lz
end
function M.snagUpdate(self, t, r0)
  if t and t.r and r0 and t.r.frame and self.throw37 == t and M.THROW_RATE ~= 1 then
    local d = t.r.frame - r0
    if d > 0 then
      t.r.frame = r0 + d * M.THROW_RATE
      if t.r.clip and t.r.clip.frames and t.r.frame > t.r.clip.frames - 0.01 then t.r.frame = t.r.clip.frames - 0.01 end
    end
  end
  local hide = false
  for _, s in ipairs(self.fx1seqs or {}) do
    if s.camRate40 then
      local clock = (self.t - s.t0) * 60
      for _, e in ipairs(s.models or {}) do
        if s.half40 and not e.half40 then -- xd40b6: the span in ticks (keys / clip frames x 2 were half ticks)
          e.half40 = true
          if e.t1 and e.t0 and not e.still then e.t1 = e.t0 + math.max(1, (e.t1 - e.t0) * 0.5) end
        end
        if not e.still and type(e.a.clip) == "table" then
          e.a.frame = math.max(0, math.min((clock - e.t0) * (M.RATE17 and 0.5 or 1), e.a.clip.frames - 0.001)) -- one clip frame a tick -- xd40b17: 0.5 a tick
        end
        if e.live and e.r and e.r.id == 2 and s.def and tostring(s.def.name):find("^wzx_snatch_attack") and type(e.a.clip) == "table" and e.a.frame < e.a.clip.frames - 1 then hide = true end -- only while the panels move
        if M.RIDE_KEEP and e.ride and e.r and e.r.attach == -1 and not e.keep40 then -- xd40b5
          e.keep40 = true
          local W = require("src.colosseum.battle.fx.WzxWalk")
          local t1 = e.ride.t0 + W.length(e.ride.r) * (s.half40 and 0.5 or 1) -- xd40b6
          if t1 > (e.t1 or 0) then e.t1 = t1; M.stats.rideKeep = (M.stats.rideKeep or 0) + 1 end
        end
      end
      -- xd40b5: the ball in the hand (an attach -1 still model, no anchor) gives way to the same ball model riding the
      -- throw's path (Dolphin sn9 +118..: one ball, flying at the camera)
      if M.RIDE_KEEP then
        local riding = {}
        for _, e in ipairs(s.models or {}) do if e.live and e.ride and e.r and e.r.model then riding[e.r.model.file or ""] = true end end
        for _, e in ipairs(s.models or {}) do
          if e.live and not e.ride and e.r and e.r.attach == -1 and e.r.model and riding[e.r.model.file or ""] then e.live = false; e.gone40 = true end
          if e.gone40 then e.live = false end
        end
      end
    end
  end
  local r = t and t.r
  if r and self.throw37 == t then
    if not M.PANEL_HIDE then hide = false end -- xd40b6
    if hide and not r.hidden then r.hidden = true; r.hid40 = true; M.stats.panelHide = (M.stats.panelHide or 0) + 1
    elseif not hide and r.hid40 then r.hidden = false; r.hid40 = nil end
  end
end

-- 14. (round 6, -- xd40b6) THE ATTACKER's SHOT when the move's sequence has no camera of its own (wzx_jisin_attack and most
--     XD "_attack" sequences: the cam36 document holds no camera for them - the game's shot comes from code, not data).
--     Dolphin mvA (EARTHQUAKE, SALAMENCE): a LOW FRONTAL shot - the eye on the target's side of the attacker, a little to
--     one side, near the ground, the attacker centred with its glow ring filling the lower frame. The port's shot was
--     over the attacker's shoulder toward the target. RECONSTRUCTED numbers (by eye on Dolphin mvA); the game's camera
--     code for it is not traced.
M.ATTACK_SHOT = { dist = 44, side = 14, up = 6, atY = 7, fov = 40 }
-- (k7: FLAMETHROWER in Dolphin mvS1r is a PROFILE shot - SALAMENCE facing right, the fire to the right; EARTHQUAKE's is
-- three-quarter front: the eye ~55 degrees round from the target's line, on the side that puts the target screen-right)
M.ATTACK_SHOT = { dist = 26, side = 38, up = 6, atY = 7, fov = 40 }
-- (sheet out/moves_sbs_v2: FLAMETHROWER / PSYCHIC / HYPER BEAM in Dolphin are WIDE profile shots - the attacker's whole
-- body in ~45 % of the width, seen from its side, ~75 degrees round from the target's line)
M.ATTACK_SHOT = { dist = 18, side = 66, up = 8, atY = 8, fov = 40 }
function M.attackShot(self)
  if not (M.ON and M.ATTACK_SHOT and self and self.xd17) then return nil end
  local X17 = require("src.xd.Xd17Battle")
  if X17.seqCam(self) then return nil end
  local f = self.xd17.focus
  if not (f and (f.kind == "attack" or f.kind == "special") and f.mon) then return nil end
  local a = self.actors and self.actors[f.mon]
  if not a then return nil end
  local ta = f.target and self.actors[f.target]
  local x, z = a.x or 0, a.z or 0
  local tx, tz = ta and ta.x or -x, ta and ta.z or -z
  local dx, dz = tx - x, tz - z
  local d = math.sqrt(dx * dx + dz * dz); if d < 1 then dx, dz, d = 0, (z >= 0) and -1 or 1, 1 end
  dx, dz = dx / d, dz / d
  local s = math.max(0.45, math.min(2.2, (a.height or 17) / 20))
  local C = M.ATTACK_SHOT
  M.stats.attackShots = (M.stats.attackShots or 0) + 1
  local y0 = a.y or 0
  return { x + dx * C.dist * s - dz * C.side * s, y0 + C.up * s, z + dz * C.dist * s + dx * C.side * s }, { x, y0 + C.atY * s, z }, C.fov
end

-- 9. (round 3) "Gotcha!": Dolphin sn9 f459 frames the thrower (Michael) for the caught line. RECONSTRUCTED framing.
M.GOTCHA_SHOT = { side = 22, up = 12, fwd = 46, atY = 10, fov = 40 }
function M.gotchaShot(self)
  if not (M.ON and M.GOTCHA_SHOT and self.snag40 and self.caught40 and self.cur and self.cur.t ~= "snagseq") then return nil end -- after the caught step only
  local caught = false
  for _, m in ipairs(self.b and self.b.sides[2] and self.b.sides[2].active or {}) do if m.caught then caught = true end end
  if not caught then return nil end
  local tr = self.trainers and self.trainers[1]
  if not tr then return nil end
  local C = M.GOTCHA_SHOT
  local x, z = tr.x or 0, tr.z or 0
  local sg = z >= 0 and -1 or 1 -- toward the foe's side
  M.stats.gotchaShots = (M.stats.gotchaShots or 0) + 1
  return { x + C.side, C.up, z + C.fwd * sg }, { x, C.atY, z }, C.fov
end

-- xdcatch6: the stage colour on parts whose GX colour comes from the VERTEX colour alone (GfxMaterial code cs 2: the
-- material diffuse is ignored there, so the tint above never reached them - XD's POKE OUT left the stage's Sky23 sky
-- at full brightness). FROM CODE (Colosseum, FORMATS "Double Team's black user": 0x8013B268 -> 0x800E5BE0 writes the
-- colour to every material record's +0x0C (default 0x7F) and recompiles the MObj = a multiply on the whole material,
-- whatever its colour source); MEASURED Dolphin wc9: the sky 75 -> 34 at the POKE OUT (= 58 / 128). The part draws
-- as vertex colour x tint (GfxMaterial product code, same alpha source) for this draw only; returns what to restore.
M.TINT_VTX66 = os.getenv("XDCATCH6_SKY") ~= "0"
function M.tintVtx66(p, d, tint)
  local code = p and p.gxCode
  if not code or code == 0 or code % 3 ~= 2 or type(d) ~= "table" then return nil end
  local GM = package.loaded["src.colosseum.render.gfx.GfxMaterial"]
  if not GM then return nil end
  local a = d[4] or 1
  local col = { tint[1], tint[2], tint[3], a }
  local enc = GM.encode(col, 3 * math.floor(code / 3)) or col
  local g = { p.gxDiffuse, p._gxPlain }
  p._gxPlain = p.diffuse -- the tinted table (the plain path: vertex x diffuse x tint)
  p.gxDiffuse = enc
  M.stats.tintVtx = (M.stats.tintVtx or 0) + 1
  return g
end

-- xdcatch6: the parts the stage colour reaches - the stage model's own and its small model sets (models/StageAnim:
-- app._stageAmb.small, drawn inside the stage's draw; on XD's stages these are the SKY). FROM CODE (Colosseum
-- 0x801D87B0: target 1 collects the room's model SETS 0x80115BD8 / 0x80113F48, not just the room model). The
-- ambient (models/Ambient) sets are left as they were (not checked).
function M.tintParts66(app, me)
  local out = {}
  for _, p in ipairs(me.parts or {}) do out[#out + 1] = p end
  local amb = app and app._stageAmb
  for _, a in ipairs(amb and amb.small or {}) do
    local mesh = a and a.m and a.m.mesh
    for _, p in ipairs(mesh and mesh.parts or {}) do out[#out + 1] = p end
  end
  if os.getenv("XDCATCH8_AMB") ~= "0" then for _, a in ipairs(amb and amb.ambient or {}) do local mesh = a and a.m and a.m.mesh; for _, p in ipairs(mesh and mesh.parts or {}) do out[#out + 1] = p end end end -- xdcatch8: + the stage's ambient (animated) model sets - target 1 colours every room model SET (Colosseum 0x801D87B0); XDCATCH8_AMB=0 = before
  return out
end

-- the stage's colour now (0..1 a channel; nil = none / white)
M.STAGE_TINT = true
function M.stageTint(app)
  local list = app and app.fx1seqs
  if not (list and #list > 0) then return nil end
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local ok, _, _, stage = pcall(SP.colours, list)
  if not (ok and stage) then return nil end
  local t = { stage[1] / 128, stage[2] / 128, stage[3] / 128 }
  if t[1] >= 0.999 and t[2] >= 0.999 and t[3] >= 0.999 then return nil end
  return t
end

-- the world-placed camera animations' turn (Xd17Battle.target): the same as the stage's
M.WORLD_CAM = true
function M.worldYaw()
  if not (M.ON and M.WORLD_CAM) or M.STAGE_YAW == 0 then return nil end
  return M.STAGE_YAW
end

-- (pure-ish) is the snag running (its HUD rule)? the throw line, the steps and the lines after them up to the command
function M.snagging(self)
  if not (M.ON and self and self.xd17) then return false end
  if self.phase == "command" then self.snag40 = nil; self.caught40 = nil; return false end
  local e = self.cur
  if e and e.t == "snagseq" then self.snag40 = true; return true end
  if not self.snag40 and e and e.t == "msg" then
    for i = 1, 3 do local q = self.queue and self.queue[i]; if q and q.t == "snagseq" then self.snag40 = true; break end end
  end
  return self.snag40 == true
end

function M.install()
  if M._installed then return end
  M._installed = true
  local BA = require("src.colosseum.battle.BattleApp")
  local oDraw3d = BA.draw3d
  BA.draw3d = function(self, ...)
    if self.xd17 then pcall(M.turnStage, self) end
    if self.xd17 and M.ARMOUR40 then for _, tr in pairs(self.trainers or {}) do pcall(M.armour, tr) end end -- xd40b5
    return oDraw3d(self, ...)
  end
  pcall(function() require("src.xd.Xd40Miss").install() end) -- xd40b14: a missed move: the lunge only, then a cut to the target (Dolphin mvShr)
  local oNext = BA.next
  BA.next = function(self, ...)
    local r = oNext(self, ...)
    local e = self.cur
    if M.ON and self.xd17 and e and e.t == "snagseq" and e.fx1seq then
      -- the step before ends now (its generators / scene models / colours with it)
      local keep = {}
      for _, s in ipairs(self.fx1seqs or {}) do
        if s.snag40 and s ~= e.fx1seq then M.stats.ended = M.stats.ended + 1 else keep[#keep + 1] = s end
      end
      self.fx1seqs = keep
      e.fx1seq.snag40 = true
      if e.step == "caught" then self.caught40 = true end -- xd40b3
      pcall(M.stepTiming, self, e, e.fx1seq)
    end
    pcall(M.snagging, self)
    return r
  end
  local oUpd = BA.update
  BA.update = function(self, dt, ...)
    local t = self.xd17 and self.throw37
    local r0 = t and t.r and t.r.frame
    local res = oUpd(self, dt, ...)
    if M.ON and self.xd17 then pcall(M.snagUpdate, self, t, r0) end
    return res
  end
  do -- xd40b5: a PARTICLE record riding a path scene (flags bit 0, anchor = the path: the throw's comet #9 on the ball's path #6)
    local SP = require("src.colosseum.battle.fx.SeqPlayer1")
    local oAnchor = SP.anchorOf
    SP.anchorOf = function(app, s, r, ...)
      if M.ON and M.PATH_RIDE and app and app.xd17 and r and r.type == 3 and (r.flags or 0) % 2 == 1 and (r.anchor or 0) > 0 and s and s.paths and s.paths[r.anchor] then
        local ok, x, y, z = pcall(M.pathPoint, app, s, s.paths[r.anchor], oAnchor)
        if ok and x then M.stats.pathRides = (M.stats.pathRides or 0) + 1; return x, y, z end
      end
      return oAnchor(app, s, r, ...)
    end
  end
  local X17 = require("src.xd.Xd17Battle")
  local oTarget = X17.target
  X17.target = function(self, ...)
    local okD, e, a, fov = pcall(M.darkShot, self)
    if okD and e then return e, a, fov end
    local okG, ge, ga, gfov = pcall(M.gotchaShot, self) -- xd40b3
    if okG and ge then return ge, ga, gfov end
    local okA, ae, aa, afov = pcall(M.attackShot, self) -- xd40b6
    if okA and ae then return ae, aa, afov end
    return oTarget(self, ...)
  end
  local B19 = require("src.colosseum.battle.Battle19")
  local oCatch, oBall = B19.catch, B19.doBall
  B19.catch = function(...)
    if M.force40 then M.stats.forced = M.stats.forced + 1; return true, 3 end
    return oCatch(...)
  end
  B19.doBall = function(self, ch, ev, ...)
    local force = M.ON and self and self.xd17 and M.FORCE_BATTLES[tonumber(self.id) or -1] and ch and ch.target and ch.target.shadowId
    M.force40 = force and true or nil
    local ok, r = pcall(oBall, self, ch, ev, ...)
    M.force40 = nil
    if not ok then error(r, 0) end
    return r
  end
end

return M
