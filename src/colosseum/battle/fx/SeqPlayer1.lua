-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A BATTLE SEQUENCE PLAYING (fx round 1): one .wzx sequence (battle/fx/
-- Fx1Import) on one battler, its records started at the game's times.
--
-- FROM CODE (start.dol):
--   * the clock: ticks (60 a second, 0x800D3088) from the sequence's start
--     (0x801DB988); a record waits until the clock reaches its start
--     (0x801DC310: anchor record / the battler's motion timing word, minus
--     its own align key - battle/fx/WzxWalk.starts), then starts once
--     (0x801D84F4, by type).
--   * type 3 (0x801D8B38): starts ONE generator - the record body's first
--     word - of its GPT1 bank (0x801190DC); a record with a share id uses
--     that record's bank. Round 35 started every descriptor no program
--     starts ("roots": RECONSTRUCTED), which put whole banks on screen at
--     once. Where: the record's role (+0x0C) 0 = the battler's position,
--     1..7 = a joint: the battler's current motion row joint word [joint]
--     (+0x08; 0x801D97F0).
--   * type 4 kind 0 (0x80137780 / 0x8013AB60 / 0x8013AD9C): colour keys
--     (two colours + a length each; the colour runs first -> second over the
--     length, then the next key; length -1 holds the mid colour) on the
--     SCREEN FILTER (target 0: 0x80168408, "filterStart"), the battle
--     STAGE's models (target 1, 836 of 955 lists) or the battler's own model
--     (target 2) (0x801D87B0; colours 0x8013B268 -> 0x800E6478 / 0x800E5BE0).
--   * type 5 (0x801D84F4 case 5): a sound effect, the body's first word (the
--     same sound table as the field's, 0x80166AB8 -> r13 - 0x7874).
--   * the battler's motion: the sequence head's motion (+0x0C, 0x801DD100).
-- RECONSTRUCTED: the generator's placement past "position + joint" (the
-- roles' scale / rotation combinations of 0x801D8E48's jump table are not
-- ported: every role faces the battler's turn), the screen filter drawn as
-- an alpha-blended full-view colour, the model colour as a multiplied tint
-- with 128 = unchanged (the keys run 128 -> 45 -> 128 to dim a battler),
-- every colour (filter or tint) ends with its sequence.
-- Type 2 (model scenes, fx follow-up): the record's scene model (Fx1Import, the importer's model path)
-- at the role's place with the battler's turn, its first clip from the record's start at 0.5 a tick,
-- shown to its last key or its clip's end (0x801D91EC's attach / scale rules are not read: RECONSTRUCTED).
-- Types 6 and type-4 kinds 1-12 are counted, not run.

local Ps = require("src.colosseum.Ps35")
local W = require("src.colosseum.battle.fx.WzxWalk")

local P = {}
P.TICK = 60
P.MAX_TIME = 8          -- seconds: a sequence never outlives this
P.MAX_STEPS = 8         -- particle steps a frame at most (a slow frame catches up over several)
P.HEIGHT = 12           -- the battler's middle when it has no skeleton (as Ps35Battle)
P.stats = { seqs = 0, gens = 0, colours = 0, sounds = 0, skipped = {}, ms = 0, particles = 0, maxParticles = 0 }

function P.data(f)
  if not f then return nil end
  if f._fx1 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, require("src.colosseum.battle.fx.Fx1Import").PATH)
    f._fx1 = ok and type(v) == "table" and v or false
  end
  return f._fx1 or nil
end

local function bankOf(f, file)
  f._fx1banks = f._fx1banks or {}
  local b = f._fx1banks[file]
  if b == nil then
    local ok, s = pcall(f.cache.read, f.cache, file)
    b = ok and type(s) == "string" and Ps.parseBank(s, 0) or false
    if b then b.bytes = s end
    f._fx1banks[file] = b
  end
  return b or nil
end
P.bankOf = bankOf

-- a bank's texture groups as Ps35Draw wants them ({ frames = { key... } }); the images decode on
-- first use (GX formats, src/colosseum/GxTexture) and stay for the battle
local function groupsOf(f, file)
  local D = P.data(f)
  local gs = D and D.groups and D.groups[file]
  if not gs then return nil end
  f._fx1groups = f._fx1groups or {}
  local out = f._fx1groups[file]
  if not out then
    out = {}
    for gi, g in ipairs(gs) do
      local fr = {}
      for ii = 1, #(g.images or {}) do fr[ii] = file .. "#" .. gi .. "#" .. ii end
      out[gi] = { frames = fr, w = g.w, h = g.h }
    end
    f._fx1groups[file] = out
  end
  return out
end

function P.image(f, key)
  f._fx1img = f._fx1img or {}
  local img = f._fx1img[key]
  if img ~= nil then return img or nil end
  img = false
  local file, gi, ii = key:match("^(.-)#(%d+)#(%d+)$")
  local D = P.data(f)
  local g = file and D and D.groups and D.groups[file] and D.groups[file][tonumber(gi)]
  local bank = g and bankOf(f, file)
  local off = g and g.images and g.images[tonumber(ii)]
  if bank and bank.bytes and off then
    local t0 = love.timer.getTime()
    local ok, rgba = pcall(require("src.colosseum.GxTexture").decode, bank.bytes, off, g.w, g.h, g.fmt)
    if ok and type(rgba) == "string" and #rgba >= g.w * g.h * 4 then
      local okI, data = pcall(love.image.newImageData, g.w, g.h, "rgba8", rgba:sub(1, g.w * g.h * 4))
      if okI then img = love.graphics.newImage(data); img:setFilter("linear", "linear") end
    end
    P.stats.decodeMs = (P.stats.decodeMs or 0) + (love.timer.getTime() - t0) * 1000
    P.stats.decoded = (P.stats.decoded or 0) + 1
  end
  f._fx1img[key] = img
  return img or nil
end

-- the battler's motion row (Cam36's pkx rows): timing words and joint words
local function motionRow(app, a, motion)
  local D = require("src.colosseum.battle.BattleCam36").data(app.f) or (P.xdRows and P.xdRows(app.f)) -- xd17: XD's motion rows (no Cam36 shot constants)
  local rows = D and D.pkx and a and D.pkx[a.archive]
  return rows and (rows[motion or 0] or rows[0]) or nil
end

-- a colour list's value now (0x8013AD9C), stepping t by `ticks`; returns rgba (0..255) and alive
local function colourStep(c, ticks)
  local key = c.keys[c.i]
  if not key then return c.last, false end
  if key.frames == -1 then
    -- held until the sequence ends (it does not keep the sequence alive)
    local m = {}
    for k = 1, 4 do m[k] = (key.a[k] + key.b[k]) * 0.5 end
    c.last, c.hold = m, true
    return m, true
  end
  while c.t >= key.frames do
    c.t = c.t - key.frames
    c.i = c.i + 1
    if not c.keys[c.i] then c.last = key.b; return key.b, false end
    key = c.keys[c.i]
    if key.frames == -1 then return colourStep(c, ticks) end
  end
  local k = key.frames > 0 and math.max(0, math.min(1, c.t / key.frames)) or 1
  local out = {}
  for j = 1, 4 do out[j] = key.a[j] + (key.b[j] - key.a[j]) * k end
  c.t = c.t + ticks
  c.last = out
  return out, true
end
P.colourStep = colourStep

-- cbfx6: COLOSSEUM's type-2 scene models run ONE clip frame a tick (MEASURED, Dolphin m3 EARTHQUAKE on 3 targets:
-- wzx_jisin_damage's cracked-ground scene (clip 50 frames, keys 0 / 30 / 100) rises with the burst ~12-16 ticks after
-- each damage shot opens (f668 -> f680..f692; its pieces come up over clip frames 15..22) and is gone ~98 ticks after
-- the shot opened (f766 up, f768 gone) = its last key 100 in ticks; at 0.5 a frame it rose ~35 ticks late and the
-- attack's ring (clip 19, keys 0 -> its clip's end, 0x801DCD34) spread at half speed for 38 ticks. The record start
-- (0x801D96A0) sets 0.5 a tick, but the scene's own clock advances it twice (same finding as XD's xd40b3 "scene clips
-- one frame a tick"). XD (cache prefix xd/ or an XD battle) keeps its own rule. CLIP1_6 = false restores 0.5.
-- cbfx7: REVERTED (CLIP1_6 = false). cbfx6 counted Dolphin's dumped frames as ticks, but Colosseum's dumps are 30 a
-- second (MEASURED: audio dump 10.84 s = 650 VIs = 325 dumped frames) and a tick is a 60 Hz VI (FROM CODE: 0x800D3634
-- frame step = VIs elapsed, min +0x58 = 2 via 0x800D3074; the sequence clock 0x801DB988 adds it). So the ring's 19
-- dumped frames for its 19-frame clip = 38 ticks = the code's 0.5 a tick (0x801D96A0).
P.CLIP1_6 = false
P.HOLD8 = true -- cbfx8: a spread hit's damage sequence lives to its end marker (s.hold8; see P.update). false = cbfx7
function P.modelRate(app)
  local f = app and app.f
  if P.CLIP1_6 and not (app and app.xd17) and f and f.cache and f.cache.prefix == "colosseum/" then return 1 end -- cbfx6
  return 0.5
end

-- start a sequence: app = the BattleApp, id = the archive id, a = the battler's actor
function P.new(app, id, a, other)
  local D = P.data(app.f)
  local def = D and D.seqs and D.seqs[id]
  if not (def and a) then return nil end
  -- the battler's motion for the sequence is the head's FIRST word (0x801DC620 stores it at the run-time
  -- +0x0C that 0x801DD100 plays and 0x801DC310 reads the timing words from): attacks 1..4, damage 8,
  -- the balls' down-in 10 (the faint). Round 36's "kind" is this word; head +0x0C is something else.
  local row = motionRow(app, a, def.kind)
  local starts = W.starts(def, row and row.t)
  local len = 0
  for i, r in ipairs(def.recs) do
    local e = starts[i] + W.length(r)
    if e > len then len = e end
  end
  -- the battler's own motion timing (the sequence lasts at least to its end mark)
  local mt = 0
  if row and row.t then for k = 0, 15 do local v = row.t[k] or 0; if v > mt then mt = v end end end
  local s = { def = def, id = id, a = a, other = other, t0 = app.t, starts = starts, len = math.max(len, mt), started = {},
    systems = {}, colours = {}, models = {}, row = row }
  P.stats.seqs = P.stats.seqs + 1
  if a.cbfx6hold and def.kind == 8 and (a.cbfx6hold == true or math.abs((app.t or 0) - a.cbfx6hold) <= 0.5) then -- cbfx6: a spread hit's hold (Cam36Battle.hold6), its damage sequence started within 0.5 s of the hit
    a.cbfx6hold = nil
    local sp = require("src.colosseum.battle.Cam36Battle").holdSpan8(app, s) -- cbfx8: the end marker (was seqSpan6)
    if sp then a.mark = sp / 2; s.hold8 = sp end -- cbfx8: s.hold8 (P.update keeps its scene models up to it)
  end
  return s
end

local function startRecord(app, s, i, r)
  local f = app.f
  if r.type == 3 then
    local src = r
    if (r.share or 0) ~= 0 then
      for _, x in ipairs(s.def.recs) do if x.id == r.share and x.bank then src = x end end
    end
    if src.xbank and P.xdBank then return P.xdBank(app, s, i, r, src, groupsOf(f, src.bank)) end -- xd17: an XD particle bank (GSparticle 3.2, src/xd/Xd17Bank)
    local bank = src.bank and bankOf(f, src.bank)
    if bank then
      local sys = Ps.new(bank)
      if sys:generator(r.gen or 0, 0, 0, 0) then
        s.systems[#s.systems + 1] = { sys = sys, groups = groupsOf(f, src.bank), r = r, done = 0, t0 = s.starts[i] }
        P.stats.gens = P.stats.gens + 1
      end
    end
  elseif r.type == 2 and r.path and not r.model then
    -- a path scene (joints + a clip, nothing to draw): what riders follow
    s.paths = s.paths or {}
    s.paths[r.id] = { path = r.path, t0 = s.starts[i], r = r }
    P.stats.paths = (P.stats.paths or 0) + 1
  elseif r.type == 2 and r.model then
    local m = P.modelOf(f, r.model)
    if m then
      local FA = require("src.colosseum.field.FieldActor")
      local x, y, z = P.anchorOf(app, s, r)
      local a = FA.new(m, nil, x, y, z, s.a.facing or 0)
      a.clip = FA.clip(m, 1) or false -- (nil would fall back to FieldActor's own clip function)
      a.frame = 0
      -- shown from its start to its last key or its clip's end (clip frames at 0.5 a tick); a still model
      -- (no clip, no key span: the balls) stays to the sequence's end
      local rate = P.modelRate(app) -- cbfx6
      local span = math.max(W.length(r), type(a.clip) == "table" and a.clip.frames / rate or 0)
      local still = span <= 1
      local e = { a = a, r = r, t0 = s.starts[i], t1 = s.starts[i] + math.max(span, 1), still = still, rate = rate }
      -- flags bit 0: it rides its anchor record's model (0x801D97F0 / 0x801DCDA8 - the ball on the throw's
      -- path scene). The path scenes (joints and clips, no mesh) are not imported: RECONSTRUCTED fallback, an
      -- arc from the battler to the other battler over the anchor record's time (40 ticks when it has none)
      if (r.flags or 0) % 2 == 1 and (r.anchor or 0) ~= 0 then
        for j, x in ipairs(s.def.recs) do
          if x.id == r.anchor then e.ride = { r = x, t0 = s.starts[j], len = math.max(W.length(x), 40) } end
        end
      end
      s.models[#s.models + 1] = e
      if not still and e.t1 > s.len then s.len = e.t1 end
      P.stats.models = (P.stats.models or 0) + 1
    end
  elseif r.type == 4 and r.cmd and r.cmd.kind == 0 and r.cmd.keys and #r.cmd.keys > 0 then
    s.colours[#s.colours + 1] = { keys = r.cmd.keys, i = 1, t = 0, target = r.cmd.target, last = nil, live = true }
    P.stats.colours = P.stats.colours + 1
  elseif r.type == 5 and r.sound and r.sound > 0 then
    if not P.MUTE then pcall(require("src.colosseum.ColosseumAudio").play, r.sound, f.cache) end
    P.stats.sounds = P.stats.sounds + 1
  else
    local k = r.type == 4 and ("cmd" .. tostring(r.cmd and r.cmd.kind)) or ("type" .. tostring(r.type))
    P.stats.skipped[k] = (P.stats.skipped[k] or 0) + 1
  end
end

-- advance; returns false when the sequence is over
function P.update(app, s)
  local clock = (app.t - s.t0) * P.TICK
  local step = math.max(0, clock - (s.clock or 0))
  s.clock = clock
  for i, r in ipairs(s.def.recs) do
    if not s.started[i] and clock >= s.starts[i] then
      s.started[i] = true
      local t0 = love.timer.getTime()
      local ok, err = pcall(startRecord, app, s, i, r)
      if not ok then P.lastError = tostring(err) end
      local ms = (love.timer.getTime() - t0) * 1000
      if ms > (P.stats.maxStartMs or 0) then P.stats.maxStartMs, P.stats.maxStartWhat = ms, s.def.name .. "#" .. r.id .. " type " .. r.type end
    end
  end
  local alive = clock < s.len
  for _, e in ipairs(s.systems) do
    local want = math.floor(clock - e.t0)
    local n = 0
    while e.done < want and n < P.MAX_STEPS do e.sys:update(); e.done = e.done + 1; n = n + 1 end
    if not e.sys:done() then alive = true end
  end
  -- cbfx8: a spread hit's damage sequence (s.hold8 = its end marker, Cam36Battle.holdSpan8) lives to its timer
  -- (FROM CODE 0x801DB988 / 0x801D842C: a running type-1 record keeps the sequence alive) and its scene models stay
  -- on their last frame until then (RECONSTRUCTED: models drawn until the sequence ends; MEASURED Dolphin m3: the
  -- cracked-ground dome is gone f768 = 200 ticks after the shot opens f668 = the marker, the port dropped it at 100).
  local hold8 = P.HOLD8 and s.hold8 and not app.xd17 and clock < s.hold8
  if hold8 then alive = true end
  for _, e in ipairs(s.models) do
    if (e.still and clock < s.len) or (not e.still and (clock < e.t1 or hold8)) then
      if not e.still then alive = true end
      e.a.frame = math.max(0, (clock - e.t0) * (e.rate or 0.5)) -- cbfx6: e.rate (P.modelRate)
      if type(e.a.clip) == "table" then e.a.frame = math.min(e.a.frame, math.max(0, e.a.clip.frames - 0.001)) end
      local x, y, z = P.anchorOf(app, s, e.r)
      e.a.world = nil
      if e.ride then
        local rider
        for _, o in ipairs(s.models) do if o.r == e.ride.r and o.live then rider = o.a end end
        local pth = s.paths and s.paths[e.ride.r.id]
        if pth then
          -- the path scene's moving joint at its clip frame (0.5 a tick), placed and turned with the battler
          local p = pth.path
          local fr = math.max(0, math.min(p.frames, math.floor((clock - pth.t0) * (s.pathRate40 or 0.5)))) -- xd40b6: XD's snag sequences set s.pathRate40 = 1 (Xd40Bfx 13); Colosseum unchanged
          local o = fr * 12
          local m = p.m
          local px, py, pz = P.anchorOf(app, s, pth.r)
          local yaw = math.rad(s.a.facing or 0)
          local c, sn = math.cos(yaw), math.sin(yaw)
          local R = { { c, 0, sn }, { 0, 1, 0 }, { -sn, 0, c } }
          local L = { { m[o + 1], m[o + 2], m[o + 3], m[o + 4] }, { m[o + 5], m[o + 6], m[o + 7], m[o + 8] }, { m[o + 9], m[o + 10], m[o + 11], m[o + 12] } }
          local W = {}
          for i2 = 1, 3 do
            for j2 = 1, 4 do
              local v = R[i2][1] * L[1][j2] + R[i2][2] * L[2][j2] + R[i2][3] * L[3][j2]
              if j2 == 4 then v = v + ({ px, py, pz })[i2] end
              W[(i2 - 1) * 4 + j2] = v
            end
          end
          W[13], W[14], W[15], W[16] = 0, 0, 0, 1
          e.a.world = function() return W end
          x, y, z = W[4], W[8], W[12]
        elseif rider then
          x, y, z = rider.x, rider.y, rider.z
        elseif s.other then
          local k = math.max(0, math.min(1, (clock - e.ride.t0) / e.ride.len))
          local x0, y0, z0 = P.anchorOf(app, s, e.ride.r)
          local o = s.other
          local x1, y1, z1 = o.x or 0, (o.y or 0) + P.HEIGHT, o.z or 0
          x, y, z = x0 + (x1 - x0) * k, y0 + (y1 - y0) * k + 20 * math.sin(math.pi * k), z0 + (z1 - z0) * k
        end
      end
      e.a.x, e.a.y, e.a.z = x, y, z
      e.live = true
    else e.live = false end
  end
  for _, c in ipairs(s.colours) do
    if c.live then
      local _, live = colourStep(c, step * (s.colRate11 or 1)) -- xd40b11: XD move sequences step their colour keys faster (Xd40Cam.COLRATE11); Colosseum nil = 1
      c.live = live
      if live and not c.hold then alive = true end
    end
  end
  if (app.t - s.t0) > P.MAX_TIME then alive = false end
  return alive
end

-- the colours now: the screen filter (target 0), the stage's (target 1) and per-battler (target 2)
-- (0x801D87B0: target 1 collects the room's model sets 0x80115BD8 / 0x80113F48 - the battle stage;
-- target 2 the battler's own character, handler +0x24)
function P.colours(list)
  local screen, stage, tints = nil, nil, {}
  for _, s in ipairs(list) do
    for _, c in ipairs(s.colours) do
      if c.last then
        if c.target == 0 then screen = c.last
        elseif c.target == 1 then stage = c.last
        else tints[s.a] = c.last end
      end
    end
  end
  return screen, tints, stage
end

-- where a record's generator sits: the battler's joint (role 1..7) or its position (role 0)
local function anchor(app, s, r)
  return P.anchorOf(app, s, r)
end
function P.anchorOf(app, s, r)
  local a = s.a
  local x, y, z = a.x or 0, (a.y or 0), a.z or 0
  if (r.role or 0) ~= 0 and s.row and s.row.j then
    local j = s.row.j[r.joint or 0]
    if r.joint == 0x10 then j = nil end
    if j and j >= 0 then
      local p = require("src.colosseum.battle.Cam36Battle").jointWorld(a, j)
      if p then return p[1], p[2], p[3] end
    end
    return x, y + P.HEIGHT, z
  end
  return x, y, z
end

-- a type-2 scene's model (FieldActor's loader); the scenes' textures join the cache's texture index once
function P.modelOf(f, rec)
  if not f._fx1texMerged then
    f._fx1texMerged = true
    local D = P.data(f)
    local idx = f.texCache and f.texCache.index
    if D and D.textures and idx and idx.textures then
      for h, t in pairs(D.textures) do if idx.textures[h] == nil then idx.textures[h] = t end end
    end
  end
  local ok, m = pcall(require("src.colosseum.field.FieldActor").model, f, rec)
  if ok and m and m.mesh then return m end
  P.lastError = "model " .. tostring(rec.file) .. ": " .. tostring(ok and m and m.err or m)
  return nil
end

-- the live scene models of every sequence (drawn by MoveFx1 inside the battle's 3D pass)
function P.liveModels(list)
  local out = {}
  for _, s in ipairs(list or {}) do for _, e in ipairs(s.models or {}) do if e.live then out[#out + 1] = e.a end end end
  return out
end

-- draw the sequence's particles (Ps35Draw), placed and turned with the battler
function P.draw(app, s, L, ui)
  if #s.systems == 0 then return end
  local Draw = require("src.colosseum.battle.fx.ParticleDraw1")
  local sc = ui.s or 1
  local m = app.vp
  m = m or ui.vp -- xd40b5: a caller outside the battle (XD's chamber / ceremony / evolution: app = { f, t, project }) has no app.vp - m[13] threw inside Draw's pcall and NOTHING was drawn (the systems ran, alive, invisible)
  local function project(px, py, pz)
    local sx, sy2, d3 = app:project(ui, L, px, py, pz)
    if not sx then return nil end
    local depth = m and (m[13] * px + m[14] * py + m[15] * pz + m[16]) or d3 or 1 -- xd40b5: no matrix -> the caller's own depth (a 3rd return) or 1
    return sx * sc + (ui.ox or 0), sy2 * sc + (ui.oy or 0), depth
  end
  local yaw = math.rad(s.a.facing or 0)
  local cy, sy = math.cos(yaw), math.sin(yaw)
  -- fx r4: the generator's scale by the battler's size class (0x801D8B38 -> 0x801D9950; the particle draw
  -- multiplies the billboard size by it, 0x8016BB68, and sub-generators inherit it, 0x80172930): offsets and
  -- sizes scaled for the draw only (the simulation keeps the game's units). Battle sequences only (app.fx1seqs);
  -- other callers (the front end's viewers) scale their own.
  local k = P.genScale(app, s)
  for _, e in ipairs(s.systems) do
    local x, y, z = anchor(app, s, e.r)
    local function world(p) return x + k * (p.x * cy + p.z * sy), y + k * p.y, z + k * (-p.x * sy + p.z * cy) end
    do local okO, R40 = pcall(function() return app.xd17 and require("src.xd.Xd40Ori").matrix(app, s, e.r) end); if okO and R40 then world = function(p) return x + k * (R40[1][1] * p.x + R40[1][2] * p.y + R40[1][3] * p.z), y + k * (R40[2][1] * p.x + R40[2][2] * p.y + R40[2][3] * p.z), z + k * (R40[3][1] * p.x + R40[3][2] * p.y + R40[3][3] * p.z) end end end -- xd40b7: XD only - a generator on a joint drawn in the joint's frame (Xd40Ori; FLAMETHROWER's +Y emission)
    local saved
    local kS = s.genSizeScale or k -- xd36c12: a caller's own size factor (XD chamber: the handle's scale sizes the flames, not their spread)
    if kS ~= 1 then
      saved = {}
      for i, p in ipairs(e.sys.particles) do saved[i] = p.size; p.size = (p.size or 1) * kS end
    end
    local ok, err = pcall(Draw.draw, e.sys, project, e.groups, function(key) return P.image(app.f, key) end,
      { world = world, envShader = s.envShader or app.envShader }) -- fx r4: a caller's PRIM / ENV shader
    if saved then for i, p in ipairs(e.sys.particles) do if saved[i] ~= nil then p.size = saved[i] end end end
    if not ok then P.lastError = tostring(err) end
    P.stats.particles = P.stats.particles + #e.sys.particles
  end
end

P.GEN_SCALE = true
function P.genScale(app, s)
  if not P.GEN_SCALE or not (app and app.fx1seqs) then return 1 end
  if s.genScale == nil then
    local inBattle = false
    for _, x in ipairs(app.fx1seqs) do if x == s then inBattle = true; break end end
    local k = 1
    if inBattle then
      local Place2 = require("src.colosseum.battle.fx.Place2")
      local D2 = Place2.data and Place2.data(app.f)
      if D2 and D2.size then k = Place2.scaleOf(D2, s.a, s.move, s.moveKind) or 1 end
    end
    s.genScale = k
  end
  return s.genScale
end

return P
