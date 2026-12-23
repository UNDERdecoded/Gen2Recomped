-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 39 (XD OPENING, -- xd39o): PROF. KRANE HELD BY CIPHER IN THE SNAG TUTORIAL BATTLE (user report: "it's saying
-- to throw a pokeball and shows the professor captured by the enemies"). Installed by XdBattle (one tagged line).
-- READ (start.dol, USA disc):
--   * the scene is ONE step function 0x80225F2C (step 0..7, jump table 0x80418730) on a battle-model handle kept in
--     r13 - 0x44B0; every caller asks 0x801F1F78 first = "the battle row's +0x12 (0x801F7D84) is 0xE0" -> BATTLE 224
--     only (SPY NAPS and his Shadow TEDDIURSA outside the HQ LAB, story 90 -> 100).
--   * step 0 (the battle's load, 0x8020D654): battle model 0x40 (0x801D2918: the battle-model table - pkx_klein_2101,
--     KRANE held by a CIPHER PEON); step 1 (0x8020D65C): placed at (78, 0, 20) turned (0, -pi/2, 0) (the r2 floats
--     -0x521C / -0x5218 / -0x5214 / -0x5210 -> 0x801D1E8C / 0x801D1E1C), shown (0x801D2888 (1)): he stands at the side
--     of the field for the whole battle.
--   * steps 3 + 4 (0x801EF088 / 0x801EF090, after the foe's "would like to battle!", before its send-out): battle
--     event 0xF9 (kind 4 -> wzx_battle_event_snatch) on KRANE's handle, the HUD off (0x801A28F4), waited to its end.
--   * step 5 (0x801EF168, once, after the intro / the Shadow spot, before the first command): event 0x13C
--     (wzx_battle_event_snatch_02) on KRANE, the HUD off, line 20484 (fight_common: "KRANE: <player>! The AURA READER
--     is responding! That's a SHADOW POKeMON!" \1n "KRANE: Hurry, <player>, hurry! Throw a POKe BALL at it!"), the
--     sequence waited out, the line closed (0x80237188).
--   * steps 6 / 7 (0x8001E7A0 / 0x8001E7C4, the command menu 0x8001E3E0): when the menu's answer is 0 (FIGHT) or 3
--     (the POKeMON page's pick) in battle 224: event 0x13C again, line 20485 (start.dol's own table: "KRANE: <player>,
--     that's not it! Hurry up and throw a POKe BALL!", window 2 through 0x80117468) and back to the command menu
--     (b 0x8001E43C): the tutorial battle cannot be fought, only a ball ends it.
-- Checked against Dolphin (kit xd/open1 frames/k1, the user's disc): the intro's two figures, the two close-ups
-- before "sent out TEDDIURSA", "?! What is that?", the HURRY line, FIGHT -> "that's not it!" and back.
-- RECONSTRUCTED: the POKeMON page's answer (3) is only blocked when a switch is chosen (a one-member party cannot);
-- the line's page break (\1n) is shown as two pages; KRANE's motion is the model's idle clip (the sequences' own
-- motion words drive the rest through SeqPlayer1). No game data here.

local M = { ON = true, stats = { attached = 0, snatch = 0, hurry = 0, notit = 0, model = 0 } }
M.BATTLE = 224                 -- the battle row's +0x12 = 0xE0 (0x801F1F78)
M.MODEL = "pkx_klein_2101"     -- battle model 0x40 (0x801D2918)
M.POS = { 78, 0, 20 }          -- game x / y / z: r2 - 0x521C / - 0x5218 / - 0x5214
M.FACING = -90                 -- game rotation y = r2 - 0x5210 (-pi/2)
-- (pure) the place in the port's battle axes. RECONSTRUCTED by the Dolphin frames (k1 361 / 961: KRANE stands just
-- right of and behind NAPS seen from the player's side): the port puts the foe at -z, the game's foe stands on the
-- +x side here, so port x = game z, port z = -game x, facing + 90 (Layout4's RotY(-90) turned half a turn)
function M.place(pos, facing)
  pos = pos or M.POS
  return pos[3], -pos[1], (facing or M.FACING) + 90
end
M.SEQ = { snatch = "wzx_battle_event_snatch", hurry = "wzx_battle_event_snatch_02", notit = "wzx_battle_event_snatch_02" } -- events 0xF9 / 0x13C
M.LINE = { hurry = 20484, notit = 20485 }
M.HUD = { snatch = false, hurry = false, notit = true } -- the HP boxes on screen while it plays (Dolphin k1 frames 481 / 931 / 1021)
M.MAX = 9.0                    -- seconds: a step's give-up cap
M.HOLD = 1.6                   -- a page stays this long once printed (A skips)
-- xd41m: Dolphin (k1 HURRY pages, 20485) keeps a printed page up with its arrow until A: the port's 1.6 s auto-advance
-- made the sheet's port frames look cut ("Hurry, ..., hurry! T" = still typing when Dolphin's page waited). WAIT_CAP =
-- a give-up (no press) so no harness can soft-lock; the game itself has none.
M.WAIT_A, M.WAIT_CAP = true, 20
-- KRANE's clip while a step runs: the model has two clips, 76 (60 frames: the idle loop the handle shows) and 77 (30
-- frames: the struggle - head down, eyes shut, as Dolphin k1 500 .. 530 / 931); RECONSTRUCTED (the sequences' motion
-- words 0 / 5 name .pkx motion rows this model's file does not carry)
M.SEQ_CLIP = 77
M.ANCHOR = "joint"             -- the step camera's anchor (see the seqCam wrapper)
-- xd39o2: the close-up's nearest point. The snatch camera's keys run the eye from 35 to 5.2 units in front of the
-- anchor (fov 32 -> 60); in Dolphin (k1 500 .. 528) the shot stops closing in about 1 s into the step and holds
-- KRANE's head and shoulders, while the keys' last frames put the eye ~2 units from his face (the face filled the
-- screen: user report). The whole camera is moved back along the anchor's forward line so the eye stays at least
-- ZMIN in front of the anchor (RECONSTRUCTED: fitted to the Dolphin frames; the game's own rule is not read).
M.ZMIN = 7

-- (pure) how far the camera must move back at frame fr so its eye stays zmin in front of the anchor
function M.push(cam, fr, zmin)
  if not zmin or not cam then return 0 end
  local ok, _, _, ez = pcall(require("src.colosseum.EventCamera").at, cam, fr)
  if not ok or type(ez) ~= "number" then return 0 end
  return math.max(0, zmin - ez)
end
M.NEAR = 0.5                   -- the near plane while a step's camera runs (the camera ends 2.6 units from his face;
                               -- the battle camera's 2 cut through it; the camera's own near is 0.1)

-- (pure) is this battle the tutorial with KRANE held?
function M.isKrane(id) return M.ON and id == M.BATTLE end

-- (pure) a line's pages: the raw string split at its \1n codes
function M.pages(raw)
  if type(raw) ~= "string" then return {} end
  local out, s = {}, raw
  while true do
    local i = s:find("\1n", 1, true)
    if not i then out[#out + 1] = s; break end
    out[#out + 1] = s:sub(1, i - 1)
    s = s:sub(i + 2)
  end
  return out
end

-- (pure) the step a command choice starts: "notit" for FIGHT (the menu's answer 0), nil otherwise
function M.blocked(stage, sel) return stage == "cmd" and sel == 1 end

-- the raw text of a line: the battle's fight table, else start.dol's own tables (Xd13Import's xd_r13: 20485)
function M.raw(self, id)
  local s = self.ctx and self.ctx.fight and self.ctx.fight[id]
  if type(s) == "string" and s ~= "" then return s end
  local f = self.f
  if f and f._x39r13 == nil then
    f._x39r13 = false
    local ok, d = pcall(f.cache.loadLua, f.cache, "data/generated/xd_r13.lua")
    if ok and type(d) == "table" then
      local function find(t, depth)
        if depth > 3 then return nil end
        for k, v in pairs(t) do
          if type(v) == "table" then
            if type(v[20485]) == "string" then return v end
            local r = find(v, depth + 1); if r then return r end
          end
        end
      end
      f._x39r13 = find(d, 0) or false
    end
  end
  local t = f and f._x39r13
  return t and t[id] or nil
end

local function playerName(self)
  local ok, n = pcall(function() local St = require("src.xd.XdState"); return St.playerName(St.get(), self.f.cache) end)
  return ok and n or "MICHAEL"
end

-- the battle's start (steps 0 + 1)
function M.attach(self)
  if not (self and M.isKrane(self.id)) then return nil end
  M.install()
  local px, pz, pf = M.place()
  local ok, a = pcall(self.actorFor, self, M.MODEL, px, pz, pf)
  local k = ok and a or nil
  if k then k.y = M.POS[2]; k.hidden = false; self.trainers.krane39 = k; M.stats.model = M.stats.model + 1 end
  self.k39 = { krane = k }
  -- steps 3 + 4: after "would like to battle!", before the foe's send-out
  local q = self.queue
  for i, e in ipairs(q) do
    if e.t == "appear" and e.side == 2 then table.insert(q, i, { t = "krane39", step = "snatch" }); break end
  end
  M.stats.attached = M.stats.attached + 1
  return self.k39
end

local function setPage(self, e)
  local raw = e.pages and e.pages[e.page]
  if not raw then self.msg = nil; return end
  self.ctx.fight = self.ctx.fight or {}
  local key = "x39_" .. e.step .. "_" .. e.page
  self.ctx.fight[key] = raw
  self.msg = { text = self:line(key, { [0x2B] = playerName(self) }), t = 0, talk39 = M.TALK[e.step] or nil }
end

-- the line's window: 20484 is the battle line (0x80237264), 20485 goes through 0x80117468 (2, ...) = the talk box
-- (window 0x52's frame: Dolphin k1 974 .. 1034 - the wide box)
M.TALK = { notit = true }
function M.drawTalk(me, ox, oy, s)
  local m = me and me.msg
  if not (m and m.text) then return false end
  local ok, ui = pcall(require("src.xd.Xd7Ui").get, me.f)
  if not (ok and ui) then return false end
  local lines = {}
  for l in (m.text .. "\n"):gmatch("(.-)\n") do lines[#lines + 1] = l end
  local n = m.full and #m.text or math.floor((m.t or 0) * require("src.colosseum.battle.BattleApp").TYPE_SPEED)
  return require("src.xd.Xd24Msg").drawTalk(ui, { pages = { lines }, page = 1, shown = n }, ox, oy, s, { arrow = m.full })
end

function M.start(self, e)
  local K = self.k39 or {}
  M.stats[e.step] = (M.stats[e.step] or 0) + 1
  e.hud0 = self.srHud
  if not M.HUD[e.step] then self.srHud = false end
  self.msg = nil
  local a = K.krane
  if a then a.hidden = false end
  if a and a.m and M.SEQ_CLIP then -- the clip KRANE plays while a step runs (see M.SEQ_CLIP)
    local FA = require("src.colosseum.field.FieldActor")
    local clip = FA.clip(a.m, M.SEQ_CLIP)
    if clip then a.clip, a.clipIx, a.frame, a.motion, a.once = clip, M.SEQ_CLIP, 0, "krane39", false; a.len = clip.frames or 30 end
  end
  local s = a and require("src.xd.Xd17Battle").startSeq(self, M.SEQ[e.step], a)
  e.seq = s
  if not s then M.stats.noSeq = (M.stats.noSeq or 0) + 1 end
  do
    local X17 = require("src.xd.Xd17Battle")
    local D = s and X17.camDoc(self.f)
    local h = D and D.seqs and D.seqs[s.id]
    M.stats["len_" .. e.step] = s and s.len or -1
    M.stats["cam_" .. e.step] = h and h.cam and h.cam.frames or -1
  end
  do -- the step waits on its sequence: the camera animation's frames at Xd17's rate (snatch 60 = 2 s: Dolphin k1 470 .. 530)
    local X17 = require("src.xd.Xd17Battle")
    local D = s and X17.camDoc(self.f)
    local h = D and D.seqs and D.seqs[s.id]
    local secs = h and h.cam and h.cam.frames and h.cam.frames / X17.ANIM_RATE or (s and (s.len or 60) / 120)
    e.len = secs and math.min(M.MAX, math.max(0.5, secs)) or 1.5
  end
  local id = M.LINE[e.step]
  if id then e.pages = M.pages(M.raw(self, id)); e.page = 1; setPage(self, e) end
end

function M.done(self, e, dt)
  local age = self.t - (e.t0 or self.t)
  if age >= M.MAX + 6 + (M.WAIT_A and M.WAIT_CAP * #(e.pages or {}) or 0) then return M.finish(self, e) end -- xd41m: + the pages' waits
  if e.pages and e.page <= #e.pages then
    local m = self.msg
    if m then
      m.t = m.t + dt
      if math.floor(m.t * require("src.colosseum.battle.BattleApp").TYPE_SPEED) >= #(m.text or "") then
        m.full = true
        m.arrow41 = M.WAIT_A or nil -- xd41m: the page's arrow (Dolphin k1: the HURRY pages and 20485 show it and wait)
        m.hold = (m.hold or 0) + dt
        if m.hold >= (M.WAIT_A and M.WAIT_CAP or M.HOLD) or m.skip then -- xd41m: every page ends \1n / \1m = wait for A
          e.page = e.page + 1
          if e.page <= #e.pages then setPage(self, e) end
        end
      end
    else e.page = e.page + 1 end
    if e.page <= #e.pages then return false end
  end
  if age < e.len then return false end
  return M.finish(self, e)
end

function M.finish(self, e)
  if not e.fin then
    e.fin = true
    self.srHud = e.hud0
    self.msg = nil
    local a = self.k39 and self.k39.krane
    if a and a.motion == "krane39" then pcall(self.play, self, a, "idle") end
    if self.xd17 then self.xd17.near39 = nil end
  end
  return true
end

function M.install()
  if M._installed then return end
  M._installed = true
  local BA = require("src.colosseum.battle.BattleApp")
  -- the camera: the step's own sequence holds its shot to the step's end (the game waits on the sequence with the
  -- line open: Dolphin k1 frames 931 .. 960 / 991 .. 1050 keep KRANE's close-up), whatever started later
  local X17 = require("src.xd.Xd17Battle")
  local function SPd(f, id) local okD, Dd = pcall(require("src.colosseum.battle.fx.SeqPlayer1").data, f); return okD and Dd and Dd.seqs and Dd.seqs[id] or nil end
  local oCam = X17.seqCam
  X17.seqCam = function(self, ...)
    local e = self and self.cur
    if e and e.t == "krane39" and e.seq and not e.fin then
      local D = X17.camDoc(self.f)
      local h = D and D.seqs and D.seqs[e.seq.id]
      if h and h.cam then
        local fr = math.min((self.t - (e.seq.t0 or self.t)) * X17.ANIM_RATE, h.cam.frames or 0)
        M.stats.camHeld = (M.stats.camHeld or 0) + 1
        if self.xd17 then self.xd17.near39 = M.NEAR end
        if M.DEBUG then local okE, ex, ey, ez, ax, ay, az, fov = pcall(require("src.colosseum.EventCamera").at, h.cam, fr); M.stats.lastCam = okE and string.format("f%.1f eye %.1f,%.1f,%.1f at %.1f,%.1f,%.1f fov %.1f", fr, ex, ey, ez, ax, ay, az, fov or -1) or "?" end
        -- the camera's anchor: the head's joint (j17 = 2) of the handle, not the handle's origin - KRANE's clip carries
        -- the model's root ~5 units forward, the camera ended inside his head (user report: "zooms in on the enemy
        -- character's chest"). M.ANCHOR = "origin" restores the origin.
        local a = e.seq.a
        if M.ANCHOR == "joint" and a and h.j17 and not e.joint39 then
          -- the handle's joint word for the head's slot (Colosseum's 0x8017865C rule, BattleCam36: row.j[j17]) in the
          -- .pkx motion row the sequence names (snatch 0, snatch_02 5; this model's rows: slot 2 = joint 12, KRANE's hips)
          local rows = D.pkx and D.pkx[a.archive]
          local sh = SPd(self.f, e.seq.id)
          local row = rows and (rows[sh and sh.motion or 0] or rows[1])
          e.joint39 = row and row.j and row.j[h.j17] or -1
        end
        if M.ANCHOR == "joint" and a and (e.joint39 or -1) >= 0 then
          local okJ, p = pcall(require("src.colosseum.battle.Cam36Battle").jointWorld, a, e.joint39)
          if okJ and p then
            if M.DEBUG then
              M.stats.anchor = string.format("slot %d joint %d off %.1f,%.1f,%.1f", h.j17, e.joint39, p[1] - (a.x or 0), p[2] - (a.y or 0), p[3] - (a.z or 0))
              local sk = a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
              if sk and not M._jdump then
                M._jdump = true
                local t = {}
                for j = 0, sk.n - 1 do local q = sk.world[j + 1]; if q and q[8] > 11 then t[#t + 1] = string.format("%d:%.1f,%.1f,%.1f", j, q[4], q[8], q[12]) end end
                M.stats.joints = table.concat(t, " ")
              end
            end
            local ax, az = p[1], p[3]
            local push = M.push(h.cam, fr, M.ZMIN) -- xd39o2: the close-up stops ZMIN from the anchor (see M.ZMIN)
            local dx, dz = p[1] - (a.x or 0), p[3] - (a.z or 0)
            local dl = math.sqrt(dx * dx + dz * dz)
            if push > 0 and dl > 1e-3 then ax, az = ax + dx / dl * push, az + dz / dl * push end
            if M.DEBUG then M.stats.push = string.format("%.2f", push) end
            return h.cam, fr, { id = e.seq.id, t0 = e.seq.t0, def = e.seq.def, a = { x = ax, z = az, y = a.y or 0, facing = a.facing } }
          end
        end
        return h.cam, fr, e.seq
      end
    end
    return oCam(self, ...)
  end
  local oNext, oDone, oKey = BA.next, BA.eventDone, BA.keypressed
  BA.next = function(self, ...)
    local K = self.k39
    local q = self.queue
    if K and not K.hurry and q and q[1] and q[1].t == "command" then
      -- step 5 before the first command, after the Shadow spot's events (ShadowReveal inserts them in front)
      local pending = false
      if not self.srIntro then
        for _, m in ipairs(self.b.sides[2].active or {}) do
          if m.shadowId and not m.purified and not (self.spot22 and self.spot22[m]) then pending = true end
        end
      end
      if not pending then K.hurry = true; table.insert(q, 1, { t = "krane39", step = "hurry" }) end
    end
    local r = oNext(self, ...)
    local e = self.cur
    if e and e.t == "krane39" then pcall(M.start, self, e) end
    return r
  end
  BA.eventDone = function(self, e, dt)
    if e and e.t == "krane39" then
      local ok, r = pcall(M.done, self, e, dt)
      if not ok then M.err = tostring(r); return M.finish(self, e) end
      return r
    end
    return oDone(self, e, dt)
  end
  BA.keypressed = function(self, key, ...)
    local K = self.k39
    local c = self.cmd
    if K and self.phase == "command" and c and (key == "return" or key == "space" or key == "z" or key == "kpenter")
      and M.blocked(c.stage, c.sel) then
      -- steps 6 / 7: FIGHT is refused, KRANE's line, back to the command menu
      pcall(self.sound, self, self.WIN and self.WIN.CMD, "decide")
      table.insert(self.queue, 1, { t = "command" })
      table.insert(self.queue, 1, { t = "krane39", step = "notit" })
      self.phase, self.cmd, self.msg = "play", nil, nil
      return true
    end
    if K and self.phase ~= "command" and self.cur and self.cur.t == "krane39" and self.msg and self.msg.full
      and (key == "return" or key == "space" or key == "z" or key == "kpenter") then
      self.msg.skip = true
      return true
    end
    return oKey(self, key, ...)
  end
end

return M
