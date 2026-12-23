-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- MATERIAL ANIMATION AT RUN TIME (models round 2): eye blinks, face swaps, colour
-- pulses, fades and scrolling textures, played on the .cmdl parts (CmdlMesh) from
-- the .cman files (models/MatAnimImport, MatAnimFormat).
--
-- What each track does (sysdolphin's MObj / TObj anim callbacks; the alpha rule and
-- the 0..1 colour scale checked on the disc: D1_garage_1F's glass, alpha 0.20 with
-- a constant track 0.797):
--   MObj  4-6 diffuse r/g/b = value (0..1), 10 alpha = 1 - value; ambient /
--         specular (1-3, 7-9) are kept but not drawn (the shader has no such terms).
--   TObj  1 TIMG: the image = the TexAnim's table[floor(value)]; 2/3 TRAU/TRAV
--         translate, 4/5 SCAU/SCAV scale (the texture matrix as the importer builds
--         it: uv * repeat / scale - translate * repeat / scale); rotation, blend not drawn;
--         12-23 KONST / TEV0 / TEV1 (the lab's and garages' light pulses) go into the part's
--         TEV record (round 4, models/TevColor: the renderer's accessor; drawn by GRAPHICS).
-- An AObj past its end frame loops (flags bit 29) or holds its last frame.
--
-- WHICH CLIP (start.dol, the model object's two layers: 0x800EC9DC / 0x800ECA78
-- joints with mask 0x1CB, 0x800EC35C / 0x800EC2A4 materials with mask 0x634):
--   * playing a motion (0x801DF070) sets flag 0x2000 (0x800EC188): the material
--     layer FOLLOWS the joint layer - MatAnimJoint k of the set with AnimJoint k, at
--     the same frame. CmdlMesh:setPose is wrapped for that.
--   * the BATTLE MODELS' BLINK (0x801DF1D0, every frame for each battle model,
--     0x801DB088): only while the eye state (+0x19) is 0 and the model has a blink
--     clip (+0x1C = .pkx header +0x20): counter += ticks (0x800D3088); from 10 ticks
--     the chance per frame is x * (2 - x) / 60 with x = (counter - 10) / 50, 1/60
--     from 60 ticks, 1 from 180; when HSD_Randf (0x801ADC7C) <= it: state 3, the
--     material layer leaves the joints (0x800EC188(m, 0)), plays the blink clip
--     from frame 0 at 0.5 per tick without looping (0x800EC208(m, 0)), counter 0.
--     The state goes back to 0 when the next motion is played. Here: the joint clip
--     changing or wrapping counts as the next motion (RECONSTRUCTED - the battle's
--     motion requests are not ported one by one).
--   * the FIELD CHARACTERS (round 4, FROM CODE): every motion call of the character code
--     (0x8018B368 / 0x8018B76C / 0x8018E1C4 / 0x8018F08C / 0x80181478 / 0x801821B8 /
--     0x80185B90) plays joint clip k AND material clip k at the same start frame, rate 0.5
--     and loop flag; nothing in start.dol picks a material clip of its own for them (no
--     timer, no HSD_Randf caller in that code). Their eyes are the motion's: clip 1 (a
--     10-frame image swap) only when motion 1 itself plays. Round 2 drove them with the
--     battle rule (MA.PEOPLE_BLINK = true brings that back).
--   * rooms and other static models: each model set's first material clip loops at
--     0.5 frames per 60 Hz tick (the rate the field natives use; RECONSTRUCTED: the
--     room's own anim driver is not read).
-- No table is made per draw for colours (two buffers per part, swapped when a value
-- changes: GfxMaterial re-encodes a part whose diffuse table changed).

local Fmt = require("src.colosseum.models.MatAnimFormat")

local MA = {}
MA.OFF = false
MA.NO_BLINK = false
-- r4: the field characters' material clip is the motion's own (start.dol's character motion calls set
-- material clip = joint clip, same frame and rate); there is no random blink for them. true = round 2's
-- reconstruction (the battle rule on clip 1).
MA.PEOPLE_BLINK = false
MA.TICKS = 60       -- the game's tick rate (60 Hz set-up)
MA.RATE = 0.5       -- material frames per tick (0x800EC308 / native rates)
MA.BLINK_MIN, MA.BLINK_RAMP, MA.BLINK_FLAT, MA.BLINK_SURE = 10, 50, 60, 180
MA.stats = { models = 0, applied = 0, blinks = 0, errors = 0 }
MA.random = math.random
MA.clock = function() return love and love.timer and love.timer.getTime() or os.clock() end

local floor = math.floor
local function bit(v, b) return floor(v / b) % 2 == 1 end
local function clamp01(v) if v ~= v then return 0 end; if v < 0 then return 0 end; if v > 1 then return 1 end; return v end

-- ---- loading -------------------------------------------------------------------------------
function MA.pathFor(file)
  if type(file) ~= "string" then return nil end
  local p, n = file:gsub("/m/([^/]+)%.cmdl$", "/a/%1.cman")
  return n == 1 and p or nil
end

function MA.attach(cm, cache, file, texCache)
  if type(cm) ~= "table" or cm.matAnim ~= nil then return false end
  cm.matAnim = false
  local path = MA.pathFor(file)
  local stored = path and cache and cache.read and cache:read(path)
  if type(stored) ~= "string" then return false end
  local bytes = Fmt.decompress(stored)
  local doc = bytes and Fmt.parse(bytes)
  if not doc then return false end
  return MA.attachDoc(cm, doc, texCache)
end

-- doc: MatAnimFormat.parse result (tests attach invented docs this way)
function MA.attachDoc(cm, doc, texCache)
  local byFirst = {}
  for _, p in ipairs(cm.parts or {}) do byFirst[p.first] = p end
  local partOf, animParts, seen = {}, {}, {}
  for k, mat in ipairs((cm.info and cm.info.materials) or {}) do partOf[k] = byFirst[(mat.first or 0) + 1] end
  for _, c in ipairs(doc.clips) do
    for _, t in ipairs(c.targets) do
      for _, m in ipairs(t.mats) do
        local p = partOf[m]
        if p and not seen[p] then
          seen[p] = true
          animParts[#animParts + 1] = p
          p._maRest = { diffuse = p.diffuse, image = p.image, env = p.env, uvScale = p.uvScale, uvOffset = p.uvOffset, translucent = p.translucent,
            bufA = { 1, 1, 1, 1 }, bufB = { 1, 1, 1, 1 }, uvS = { 1, 1 }, uvO = { 0, 0 } }
        end
      end
    end
  end
  cm.matAnim = { doc = doc, partOf = partOf, animParts = animParts, texCache = texCache, stamp = 0, images = {} }
  MA.stats.models = MA.stats.models + 1
  return true
end

-- ---- sampling ------------------------------------------------------------------------------
local A, TC
local function sample(doc, tr, f)
  local keys = Fmt.keys(doc, tr)
  if not keys then return nil end
  A = A or require("src.colosseum.HsdAnim")
  return A.evaluate(keys, f + (tr.start or 0))
end

local function localFrame(t, frame)
  local e = t.ending or 0
  if frame > e then
    if bit(t.flags or 0, 0x20000000) and e > 0 then return frame % e end
    return e
  end
  if frame < 0 then return 0 end
  return frame
end

local function imageOf(ma, name)
  if not name then return nil end
  local v = ma.images[name]
  if v == nil then
    local ok, img = false, nil
    if ma.texCache and ma.texCache.get then ok, img = pcall(ma.texCache.get, ma.texCache, name) end
    v = ok and img or false
    ma.images[name] = v
  end
  return v or nil
end

local function setDiffuse(p, r, g, b, a)
  local rest = p._maRest
  local d = p.diffuse
  if d and d[1] == r and d[2] == g and d[3] == b and d[4] == a then return end
  local nb = (d == rest.bufA) and rest.bufB or rest.bufA
  nb[1], nb[2], nb[3], nb[4] = r, g, b, a
  p.diffuse = nb
end

local function applyTarget(ma, t, frame, stamp)
  local doc = ma.doc
  local f = localFrame(t, frame)
  local rest = t.rest
  if t.kind == Fmt.KIND_MOBJ then
    local r, g, b, a = rest[1], rest[2], rest[3], rest[4]
    for _, tr in ipairs(t.tracks) do
      local ty = tr.type
      if ty >= 4 and ty <= 6 or ty == 10 then
        local v = sample(doc, tr, f)
        if v then
          if ty == 4 then r = clamp01(v) elseif ty == 5 then g = clamp01(v) elseif ty == 6 then b = clamp01(v) else a = clamp01(1 - v) end
        end
      end
    end
    for _, m in ipairs(t.mats) do
      local p = ma.partOf[m]
      if p then
        -- story61: in a ROOM / static model (MA.ambient) an OPAQUE material (no XLU render mode bit, no PE blend:
        -- rest not translucent) is drawn with blending off, so its alpha track changes nothing (Phenac PC basement:
        -- the room's main MObj has a 0.2..1 alpha flicker - the walls went see-through to black). RECONSTRUCTED:
        -- HSD's opaque pass (no blend, alpha compare always) - not checked in Dolphin; characters keep the old rule
        local pa = a
        if ma.static61 and MA.OPAQUE_ALPHA61 ~= false and not p._maRest.translucent then pa = (p._maRest.diffuse and p._maRest.diffuse[4]) or 1 end
        setDiffuse(p, r, g, b, pa) -- the part's colour is the material colour (CmdlMesh: diffuse / 255)
        p.translucent = p._maRest.translucent or pa < 0.98
        p._maStamp = stamp
      end
    end
  elseif t.layer > Fmt.LAYER_NONE then require("src.colosseum.render.gfx.GfxLayers").anim(ma, t, f, stamp, sample, imageOf) -- gfx: extra TObj layers (Spinda's eyes)
  elseif t.layer ~= Fmt.LAYER_NONE then
    local rS, rT, sS, sT, tS, tT = rest[1], rest[2], rest[3], rest[4], rest[5], rest[6]
    local img, uvTouched, tevV
    for _, tr in ipairs(t.tracks) do
      local ty = tr.type
      if ty == 1 and #t.images > 0 then
        local v = sample(doc, tr, f)
        if v then
          local ix = t.images[floor(v + 1e-4) + 1] or t.images[#t.images]
          img = imageOf(ma, doc.images[ix])
        end
      elseif ty >= 2 and ty <= 5 then
        local v = sample(doc, tr, f)
        if v then
          uvTouched = true
          if ty == 2 then tS = v elseif ty == 3 then tT = v elseif ty == 4 then sS = v else sT = v end
        end
      elseif ty >= 12 and ty <= 23 then
        -- r4: KONST / TEV0 / TEV1 (the lab / garage pulses) into the part's TEV record (models/TevColor)
        local v = sample(doc, tr, f)
        if v then
          tevV = tevV or {}
          tevV[#tevV + 1] = ty; tevV[#tevV + 1] = v
        end
      end
    end
    if tevV then
      TC = TC or require("src.colosseum.models.TevColor")
      for _, m in ipairs(t.mats) do
        local p = ma.partOf[m]
        local rec = p and p.tevLayers and p.tevLayers[t.layer]
        if rec then
          for i = 1, #tevV, 2 do TC.track(rec, tevV[i], tevV[i + 1]) end
          p._maStamp = stamp
        end
      end
    end
    for _, m in ipairs(t.mats) do
      local p = ma.partOf[m]
      if p then
        local pr = p._maRest
        if t.layer == Fmt.LAYER_ENV then
          if img then p.env = img end
        else
          if img then p.image = img end
          if uvTouched then
            local us = math.abs(sS) > 1e-6 and rS / sS or 1
            local ut = math.abs(sT) > 1e-6 and rT / sT or 1
            pr.uvS[1], pr.uvS[2] = us, ut
            pr.uvO[1], pr.uvO[2] = -tS * us, -tT * ut
            p.uvScale, p.uvOffset = pr.uvS, pr.uvO
          end
        end
        p._maStamp = stamp
      end
    end
  end
end

local function restore(p)
  local r = p._maRest
  p.diffuse, p.image, p.env, p.uvScale, p.uvOffset, p.translucent = r.diffuse, r.image, r.env, r.uvScale, r.uvOffset, r.translucent
  if p.layers then require("src.colosseum.render.gfx.GfxLayers").restore(p) end -- gfx: extra TObj layers back to rest
  if p.tevLayers then -- r4: the TEV registers back to the .ctev values
    TC = TC or require("src.colosseum.models.TevColor")
    for _, rec in pairs(p.tevLayers) do TC.restore(rec) end
  end
end

-- Pose the materials: list = { clipIndex, frame, clipIndex, frame, ... } (clip indices
-- into the .cman's clips). Parts no listed clip animates go back to their rest.
function MA.apply(cm, list)
  local ma = cm and cm.matAnim
  if not ma then return false end
  ma.stamp = ma.stamp + 1
  local stamp = ma.stamp
  if list then
    for i = 1, #list, 2 do
      local c = ma.doc.clips[list[i]]
      if c then for _, t in ipairs(c.targets) do applyTarget(ma, t, list[i + 1] or 0, stamp) end end
    end
  end
  for _, p in ipairs(ma.animParts) do
    if p._maStamp ~= stamp then
      if p._maTouched then restore(p); p._maTouched = nil end
    else
      p._maTouched = true
    end
  end
  MA.stats.applied = MA.stats.applied + 1
  return true
end

function MA.restoreAll(cm)
  local ma = cm and cm.matAnim
  if not ma then return end
  for _, p in ipairs(ma.animParts) do if p._maTouched then restore(p); p._maTouched = nil end end
end

-- ---- the clip a joint clip carries + the blink -------------------------------------------------
function MA.clipFor(ma, set, k) local s = ma.doc.bySet[set]; return s and s[k] or nil end

-- the battle models' blink chance for a counter (ticks since it may blink), 0x801DF1D0
function MA.blinkChance(counter)
  if counter < MA.BLINK_MIN then return 0 end
  if counter >= MA.BLINK_SURE then return 1 end
  if counter >= MA.BLINK_FLAT then return 1 / 60 end
  local x = (counter - MA.BLINK_MIN) / MA.BLINK_RAMP
  return x * (2 - x) * (1 / 60)
end

-- per-owner eye state: { clip, frame, t, mode ("follow" | "blink" | "held"), counter, bframe }
function MA.eyeStep(st, eyes, ticks, rnd)
  if not (eyes and eyes.blink) or MA.NO_BLINK then st.mode = "follow"; return end
  if st.mode == "follow" then
    st.counter = (st.counter or 0) + ticks
    -- once per 60 Hz frame in the game: over `ticks` ticks the chance compounds
    local p = MA.blinkChance(st.counter)
    if p >= 1 or (p > 0 and (rnd or MA.random)() <= 1 - (1 - p) ^ math.max(1, ticks)) then
      st.mode, st.bframe, st.counter = "blink", 0, 0
      MA.stats.blinks = MA.stats.blinks + 1
    end
  elseif st.mode == "blink" then
    st.counter = 0
    st.bframe = (st.bframe or 0) + ticks * MA.RATE
  end
end

-- CmdlMesh:setPose(clip, frame) wrapper body. owner: the actor drawn (per-actor blink state)
function MA.posed(cm, clip, frame, owner)
  local ma = cm.matAnim
  if not ma or MA.OFF then return end
  owner = owner or cm
  local st = owner._maEye
  if not st then st = { mode = "follow", counter = 0, t = MA.clock() }; owner._maEye = st end
  local now = MA.clock()
  local ticks = (now - (st.t or now)) * MA.TICKS
  if ticks < 0 then ticks = 0 elseif ticks > 10 then ticks = 10 end
  st.t = now
  -- a new motion (the clip changed or wrapped): the material layer follows the joints again
  if clip ~= st.clip or (frame or 0) + 1e-3 < (st.frame or 0) then
    if st.mode ~= "follow" then st.mode = "follow"; st.counter = 0 end
    st.clip = clip
  end
  st.frame = frame or 0
  local eyes = ma.doc.eyes
  if eyes and eyes.people and not MA.PEOPLE_BLINK then eyes = nil end -- r4: field characters have no blink driver (from code)
  MA.eyeStep(st, eyes, ticks)
  local follow = clip and clip._maSet and MA.clipFor(ma, clip._maSet, clip._maK) or nil
  local list = owner._maList or {}
  owner._maList = list
  for i = #list, 1, -1 do list[i] = nil end
  if follow then list[1], list[2] = follow, owner.matFrame or frame or 0 end -- r4: owner.matFrame = a material clock of its own (models/RoomAnim)
  if st.mode ~= "follow" then
    local bc = MA.clipFor(ma, 1, eyes.blink)
    local c = bc and ma.doc.clips[bc]
    if c then
      local e = c.frames or 0
      if st.bframe >= e then st.mode = "held"; st.bframe = e end
      list[#list + 1], list[#list + 2] = bc, st.bframe
    else
      st.mode = "follow"
    end
  end
  MA.apply(cm, list)
end

-- static models (rooms, props without a pose): every set's first clip, looping in time
function MA.ambient(cm)
  local ma = cm.matAnim
  if not ma or MA.OFF then return end
  ma.static61 = true -- story61: the opaque-alpha rule (applyTarget)
  if cm._maHold then return end -- xd39o4: a script holds this model's material clip (XD 45.19: src/xd/Xd39Lights applies it)
  local list = ma.ambientList
  if not list then
    list = {}
    for set, ks in pairs(ma.doc.bySet) do if ks[1] then list[#list + 1] = ks[1]; list[#list + 1] = 0 end end
    ma.ambientList = list
    ma.t0 = MA.clock()
  end
  if #list == 0 then return end
  local f = (MA.clock() - ma.t0) * (cm._maRate or MA.TICKS * MA.RATE) -- r4: cm._maRate frames a second (0.35 a tick in 15 floors, models/RoomAnim)
  for i = 2, #list, 2 do
    local c = ma.doc.clips[list[i - 1]]
    local e = c and c.frames or 0
    list[i] = e > 0 and f % e or 0
  end
  MA.apply(cm, list)
end

-- ---- install (CmdlMesh's "-- models" line) --------------------------------------------------
function MA.install(CM)
  if MA.installed or type(CM) ~= "table" then return end
  MA.installed = true
  local oLoad = CM.load
  CM.load = function(cache, file, texCache, ...)
    local obj, e = oLoad(cache, file, texCache, ...)
    if type(obj) == "table" and not MA.OFF then
      local ok, er = pcall(MA.attach, obj, cache, file, texCache)
      if not ok then MA.stats.errors = MA.stats.errors + 1; MA.stats.lastError = er end
      pcall(require("src.colosseum.models.Skin43").attach, obj, cache, file) -- the per-frame envelope model matrix
      pcall(require("src.colosseum.models.Billboard").attach, obj) -- billboard joints
      pcall(require("src.colosseum.models.HsdIK").attach, obj, cache, file) -- round 3: the game's IK solve (.cik)
      pcall(require("src.colosseum.models.TevColor").attach, obj, cache, file) -- round 4: TObj TEV / KONST colours (.ctev)
      pcall(require("src.colosseum.models.TexAlpha").attach, obj) -- round 5: a base map's alpha only where its ALPHAMAP says
      MA.wrapActor()
    end
    return obj, e
  end
  local oPose = CM.setPose
  CM.setPose = function(self, clip, frame, ...)
    local r = oPose(self, clip, frame, ...)
    if self.matAnim then
      local ok, er = pcall(MA.posed, self, clip, frame, MA.owner)
      if not ok then MA.stats.errors = MA.stats.errors + 1; MA.stats.lastError = er end
      self._maPosed = true
    end
    return r
  end
  local oDraw = CM.draw
  CM.draw = function(self, vp, opts, ...)
    if self.matAnim and not self.skin then pcall(MA.ambient, self) end
    if self.parts and self.parts[1] and self.parts[1]._ta then require("src.colosseum.models.TexAlpha").ensure(CM) end -- round 5
    if self._bill and opts and opts.view then pcall(require("src.colosseum.models.Billboard").apply, self, opts.view) end
    if self._maHide then
      -- a room whose moving parts are drawn by their own models (models/Ambient)
      local all = self.parts
      local okV, vis = pcall(require("src.colosseum.models.Ambient").visible, self)
      if okV and vis then self.parts = vis end
      local ok, r = pcall(oDraw, self, vp, opts, ...)
      self.parts = all
      if not ok then error(r, 0) end
      return r
    end
    return oDraw(self, vp, opts, ...)
  end
  local okC, Canm = pcall(require, "src.colosseum.CanmFormat")
  if okC and Canm and Canm.decodeClip and not Canm._maWrapped then
    Canm._maWrapped = true
    local oDec = Canm.decodeClip
    Canm.decodeClip = function(parsed, i, ...)
      local d = oDec(parsed, i, ...)
      if type(d) == "table" and d._maSet == nil and parsed and parsed.clips and parsed.clips[i] then
        local set, k = parsed.clips[i].set or 1, 0
        for j = 1, i do if (parsed.clips[j].set or 1) == set then k = k + 1 end end
        d._maSet, d._maK = set, k
      end
      return d
    end
  end
end

-- the field's actors (FieldActor:draw) pose a shared mesh: their blink state is their own
function MA.wrapActor()
  if MA.actorWrapped then return end
  local FA = package.loaded["src.colosseum.field.FieldActor"]
  if type(FA) ~= "table" or type(FA.draw) ~= "function" then return end
  MA.actorWrapped = true
  local oDraw = FA.draw
  FA.draw = function(self, ...)
    local prev = MA.owner
    MA.owner = self
    local ok, r = pcall(oDraw, self, ...)
    MA.owner = prev
    if not ok then error(r, 0) end
    return r
  end
end

return MA
