-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD-CACHE-32 (-- xd32c): HSD JOINT VISIBILITY TRACKS (FObj type 12, HSD_A_J_BRANCH) as per-joint scale.
--
-- No love.* here (importer + tests). HsdAnim.CHANNEL has no channel for type 12, so a set whose clips only switch
-- joints on / off (XD's POKe SPOT tray: esaba_*'s set 1 - j3 the snack, HIDDEN, under j2 (HIDDEN), j4 .. j12
-- nine HIDDEN instances of it; clip k = j2 + the first k - 1 instances shown, the rest hidden) imported as nothing:
-- every joint is HIDDEN, so the decode has no mesh, and the clips have no track.
--
-- The game: a BRANCH key's value switches the joint's HIDDEN flag (value 0 = hidden, otherwise shown) for the joint
-- and its subtree (HSD's "flags all": an instance joint's child is not part of its subtree - the instance draws its
-- child only while the instance joint itself is shown).
-- The port (only for importers that ask: XdImport's opts.branchVis32 -> RoomProps.build env.branchVis; Colosseum
-- unchanged):
--   * M.showJoints(dat, set) = the JObjs under a BRANCH joint (the joint, its children, and the instanced child of an
--     instance joint) -> HsdScene opts.showHidden decodes their DObjs although HIDDEN;
--   * M.addTracks(dat, set, clips, jointCount): each BRANCH track becomes three scale tracks (channels 7 .. 9) holding
--     restScale (shown) or 0 (hidden) as CON (step) keys, one per frame 0 .. ceil(end) (sampled with HsdAnim.sample,
--     so the original key ops / start are kept); a joint that has its own scale track keeps it (no BRANCH scale).
--     Scale 0 under a joint collapses its whole subtree (Skeleton: world = parent x local; HsdScl's compensation
--     skips uniform scales), so a hidden j2 hides its j3, a hidden instance hides its copy (Instance12 copy joints).
-- RECONSTRUCTED: the threshold (shown when value >= 0.5; the disc's tray keys are exactly 0 / 1).

local M = {}

M.TYPE = 12
-- xdre42 (XD cache 42): JOINT TRACK TYPE 11 = node visibility (FROM CODE 0x80251D38 / 0x80251D60: value > 0 shown, as
-- BRANCH; kit xd/open1 NOTES_xdopen27 CKPT 1). The opening's near sea (opening_event 0x2053) J2 is HIDDEN with a type-11
-- track - shown only in clip 0 (scene 7), fading by its material alpha track 10 (MatAnim: alpha = 1 - value). Only the
-- CHARACTER-model path (charShow15 / charTracks15: XdImport + CHARVIS15) reads type 11; room prop sets (showJoints /
-- addTracks for RoomProps) stay type 12 only. XDRE42VIS=0 = before.
M.TYPE11 = 11
M.VIS11 = not (os and os.getenv and os.getenv("XDRE42VIS") == "0")
-- sysdolphin: NODE (11) sets / clears the HIDDEN flag of the joint ONLY (BRANCH: the joint + its subtree). The port shows /
-- hides by scale, which would collapse a joint's children too, and its rewrite of a joint's own scale tracks stops at
-- MAX_FRAMES - so type 11 is taken ONLY for a HIDDEN LEAF joint (JObj flags 0x10, no child, not an instance): a part the
-- port never drew before (the near sea's J2 / J3). A shown joint with a NODE track keeps drawing as before (first build of
-- v42 took every type-11 joint and rewrote ~120 character clips - too broad).
function M.node11ok(dat, j)
  if not j then return false end
  local fl = dat:u32(j + 4)
  return math.floor(fl / 0x10) % 2 == 1 and math.floor(fl / 0x1000) % 2 == 0 and not dat:ptr(j + 8)
end
M.THRESHOLD = 0.5
M.MAX_FRAMES = 600 -- per-frame keys for clips up to this long (longer: keys at the original key times only)
M.stats = { sets = 0, tracks = 0, shown = 0 }

local floor = math.floor

local function isInstance(dat, j) return floor(dat:u32(j + 4) / 0x1000) % 2 == 1 end

-- the set's JObjs in skeleton order (child before next; an instance joint's child is not walked: RoomProps.countJoints)
function M.jointList(dat, root)
  local list, guard = {}, 0
  local function walk(j)
    while j and guard < 4096 do
      guard = guard + 1
      list[#list + 1] = j
      local c = dat:ptr(j + 8)
      if c and not isInstance(dat, j) then walk(c) end
      j = dat:ptr(j + 0x0C)
    end
  end
  walk(root)
  return list
end

-- { [joint index] = true } for every joint that has a type-12 FObj in any of the set's clips
function M.branchJoints(dat, set, vis11) -- xdre42: vis11 = also type-11 (node visibility) tracks (character path only)
  local out, any = {}, false
  for _, aj in ipairs(set.anims or {}) do
    local index, guard = 0, 0
    local function walk(n)
      while n and guard < 8192 do
        guard = guard + 1
        index = index + 1
        local aobj = dat:ptr(n + 8)
        local f = aobj and dat:ptr(aobj + 8)
        local fg = 0
        while f and fg < 64 do
          fg = fg + 1
          local ty42 = dat:u8(f + 0x0C)
          if ty42 == M.TYPE then out[index] = true; any = true elseif vis11 and ty42 == M.TYPE11 then out[index] = out[index] or M.TYPE11; any = true end -- xdre42: + type 11 when asked (value 11 = NODE only)
          f = dat:ptr(f)
        end
        local c = dat:ptr(n)
        if c then walk(c) end
        n = dat:ptr(n + 4)
      end
    end
    walk(aj)
  end
  return any and out or nil
end

-- { [JObj offset] = true }: the BRANCH joints, their subtrees, and the instanced children (and their subtrees) of
-- instance joints in there; nil when the set has no BRANCH track
function M.showJoints(dat, set, vis11) -- xdre42: vis11 (character path only)
  local bj = set and set.root and M.branchJoints(dat, set, vis11)
  if not bj then return nil end
  local list = M.jointList(dat, set.root)
  local show, guard = {}, 0
  local function sub(j)
    if not j or show[j] or guard > 4096 then return end
    guard = guard + 1
    show[j] = true
    local c = dat:ptr(j + 8)
    while c and guard < 4096 do sub(c); c = dat:ptr(c + 0x0C) end
  end
  for i, kind in pairs(bj) do
    local j = list[i]
    if j and kind == M.TYPE11 then if M.node11ok(dat, j) then show[j] = true end -- xdre42: NODE = a hidden leaf joint only
    elseif j then show[j] = true; local c = dat:ptr(j + 8); while c and guard < 4096 do sub(c); c = dat:ptr(c + 0x0C) end end
  end
  return show
end

local function f32bytes(v)
  if v == 0 then return "\0\0\0\0" end
  local sign = 0
  if v < 0 then sign = 1; v = -v end
  local m, e = math.frexp(v) -- v = m * 2^e, 0.5 <= m < 1
  local exp = e + 126
  local mant = floor((m * 2 - 1) * 8388608 + 0.5)
  if mant >= 8388608 then mant = 0; exp = exp + 1 end
  local u = sign * 2147483648 + exp * 8388608 + mant
  return string.char(u % 256, floor(u / 256) % 256, floor(u / 65536) % 256, floor(u / 16777216) % 256)
end
M.f32bytes = f32bytes

local function packed(n)
  local out = {}
  repeat
    local b = n % 128
    n = floor(n / 128)
    out[#out + 1] = string.char(n > 0 and b + 128 or b)
  until n == 0
  return table.concat(out)
end

-- a CON key stream (value format f32): keys = { {frame, value} } sorted, frames >= 0
function M.encodeCon(keys)
  local out = {}
  for i, k in ipairs(keys) do
    local nxt = keys[i + 1]
    local wait = nxt and math.max(0, floor(nxt[1] - k[1] + 0.5)) or 0
    out[#out + 1] = string.char(0x01) .. f32bytes(k[2]) .. packed(wait)
  end
  return table.concat(out)
end

-- clips: RoomProps.clips' list (one per set.anims, same order). Adds the scale tracks; returns the count added.
function M.addTracks(dat, set, clips, jointCount)
  local A = require("src.colosseum.HsdAnim")
  if not clips or #clips ~= #(set.anims or {}) then return 0 end -- clips[k] must be set.anims[k]'s
  local list = M.jointList(dat, set.root)
  local added = 0
  for ci, aj in ipairs(set.anims or {}) do
    local clip = clips[ci]
    if clip then
      local hasScale = {}
      for _, t in ipairs(clip.tracks or {}) do if t.channel >= 7 and t.channel <= 9 then hasScale[t.joint] = true end end
      local index, guard = 0, 0
      local found = {}
      local function walk(n)
        while n and guard < 8192 do
          guard = guard + 1
          index = index + 1
          local aobj = dat:ptr(n + 8)
          local f = aobj and dat:ptr(aobj + 8)
          local fg = 0
          while f and fg < 64 do
            fg = fg + 1
            local data, len = dat:ptr(f + 0x10), dat:u32(f + 4)
            if dat:u8(f + 0x0C) == M.TYPE and data and len > 0 and 0x20 + data + len <= #dat.raw then
              local ok, keys = pcall(A.decodeKeys, dat.raw, 0x20 + data, len, dat:u8(f + 0x0D), dat:u8(f + 0x0E))
              if ok and #keys > 0 then found[#found + 1] = { joint = index, track = { start = dat:f32(f + 8), keys = keys } } end
            end
            f = dat:ptr(f)
          end
          local c = dat:ptr(n)
          if c then walk(c) end
          n = dat:ptr(n + 4)
        end
      end
      walk(aj)
      local frames = clip.frames or 0
      for _, b in ipairs(found) do
        local j = list[b.joint]
        if j and b.joint <= jointCount and not hasScale[b.joint] then
          local times = {}
          if frames <= M.MAX_FRAMES then
            for fr = 0, math.ceil(frames) do times[#times + 1] = fr end
          else
            for _, k in ipairs(b.track.keys) do local fr = k[1] - (A.startSign or 1) * b.track.start; if fr >= 0 then times[#times + 1] = fr end end
            if #times == 0 or times[1] > 0 then table.insert(times, 1, 0) end
          end
          local vis = {}
          for i, fr in ipairs(times) do
            local v = A.sample(b.track, fr) or 0
            vis[i] = v >= M.THRESHOLD and 1 or 0
            if vis[i] == 1 then M.stats.shown = M.stats.shown + 1 end
          end
          for axis = 1, 3 do
            local s = dat:f32(j + 0x20 + (axis - 1) * 4)
            if s ~= s then s = 1 end
            local keys = {}
            for i, fr in ipairs(times) do
              if i == 1 or vis[i] ~= vis[i - 1] or i == #times then keys[#keys + 1] = { fr, vis[i] * s } end
            end
            clip.tracks[#clip.tracks + 1] = { joint = b.joint, channel = 6 + axis, vfmt = 0x00, sfmt = 0x00, start = 0,
              bytes = M.encodeCon(keys), branch32 = true }
            added = added + 1
          end
        end
      end
    end
  end
  if added > 0 then M.stats.sets = M.stats.sets + 1; M.stats.tracks = M.stats.tracks + added end
  return added
end

-- xd39o15: CHARACTER MODELS (XD's type-0x04 skinned scene_data models; ColosseumImport._model / _anims, only when the
-- importer asks: XdImport + ColosseumImport.CHARVIS15). FROM THE DISC (kit xd/open15 tools/vis15.lua): the opening's
-- darklugia_0100 joint 35 is HIDDEN + RBILLBOARD (kind 4) with a BRANCH track in clips 0 / 3 / 8 / 75 - 78 (75: shown all
-- clip; 76: shown frames 0 - 18, hidden 19 - 30; the others hidden) AND scale tracks of its own - SHADOW LUGIA's red eye
-- flare in Dolphin's scene 11 (kit xd/open1 shots l11c3 / l11c4). Prop sets keep a joint's own scale and drop its
-- BRANCH (addTracks); here the joint's own scale tracks are multiplied by the visibility instead (the game: the HIDDEN
-- flag and the scale are independent, so shown x scale draws the same), the other axes get addTracks' step keys.
-- (pure) { [JObj] = true } over every set of the scene_data (showJoints per set), or nil when none has a BRANCH track
function M.charShow15(dat)
  local okS, sets = pcall(require("src.colosseum.RoomProps").sets, dat)
  if not okS then return nil end
  local all, any = {}, false
  for _, set in ipairs(sets or {}) do
    local show = set.root and M.showJoints(dat, set, M.VIS11) -- xdre42: + type-11 node visibility
    if show then for j in pairs(show) do all[j] = true; any = true end end
  end
  return any and all or nil
end

-- a key stream (value format f32) with each key's own op: keys = { {frame, value, op} } (op 1 CON, 2 LIN)
function M.encodeOps15(keys)
  local out = {}
  for i, k in ipairs(keys) do
    local nxt = keys[i + 1]
    local wait = nxt and math.max(0, floor(nxt[1] - k[1] + 0.5)) or 0
    out[#out + 1] = string.char(k[3] or 0x01) .. f32bytes(k[2]) .. packed(wait)
  end
  return table.concat(out)
end

-- set = RoomProps.sets' record; byK = { [k] = clip of set.anims[k] } (the importer's clips, joints already + base);
-- base = the set's first joint number - 1 in the model's skeleton. Returns the count of tracks added or rewritten.
function M.charTracks15(dat, set, byK, base, jointCount)
  local A = require("src.colosseum.HsdAnim")
  if not (set and set.root and byK) then return 0 end
  local list = M.jointList(dat, set.root)
  local n = 0
  local seen33, hasBy33 = {}, {} -- xd33c: BRANCH joints over every clip / per clip
  for ci, aj in ipairs(set.anims or {}) do
    local clip = byK[ci]
    if clip then
      local index, guard, found = 0, 0, {}
      hasBy33[ci] = {} -- xd33c
      local function walk(nd)
        while nd and guard < 8192 do
          guard = guard + 1
          index = index + 1
          local aobj = dat:ptr(nd + 8)
          local f = aobj and dat:ptr(aobj + 8)
          local fg = 0
          while f and fg < 64 do
            fg = fg + 1
            local data, len = dat:ptr(f + 0x10), dat:u32(f + 4)
            local ty42 = dat:u8(f + 0x0C)
            if (ty42 == M.TYPE or (M.VIS11 and ty42 == M.TYPE11)) and data and len > 0 and 0x20 + data + len <= #dat.raw then -- xdre42: + type 11
              local ok, keys = pcall(A.decodeKeys, dat.raw, 0x20 + data, len, dat:u8(f + 0x0D), dat:u8(f + 0x0E))
              if ok and #keys > 0 and (ty42 ~= M.TYPE11 or M.node11ok(dat, list[index])) then found[#found + 1] = { joint = index, track = { start = dat:f32(f + 8), keys = keys }, t11 = ty42 == M.TYPE11 } end -- xdre42: NODE only on a hidden leaf joint
            end
            f = dat:ptr(f)
          end
          local c = dat:ptr(nd)
          if c then walk(c) end
          nd = dat:ptr(nd + 4)
        end
      end
      walk(aj)
      local frames = math.min(clip.frames or 0, M.MAX_FRAMES)
      for _, b in ipairs(found) do
        local j, g = list[b.joint], b.joint + (base or 0)
        seen33[b.joint] = true; hasBy33[ci][b.joint] = true -- xd33c
        if j and g <= (jointCount or math.huge) then
          local vis = {}
          for fr = 0, math.ceil(frames) do local v42 = A.sample(b.track, fr) or 0; vis[fr] = ((b.t11 and v42 > 0) or (not b.t11 and v42 >= M.THRESHOLD)) and 1 or 0 end -- xdre42: type 11 = value > 0 (FROM CODE)
          local own = {}
          for _, t in ipairs(clip.tracks or {}) do if t.joint == g and t.channel >= 7 and t.channel <= 9 then own[t.channel] = t end end
          for axis = 1, 3 do
            local t = own[6 + axis]
            local val
            if t then
              local okK, keys = pcall(A.decodeKeys, t.bytes, 0, #t.bytes, t.vfmt, t.sfmt)
              if okK and #keys > 0 then val = function(fr) return A.evaluate(keys, fr + (A.startSign or 1) * (t.start or 0)) or 0 end end
            end
            if not val then
              local s = dat:f32(j + 0x20 + (axis - 1) * 4)
              if s ~= s then s = 1 end
              val = function() return s end
            end
            local keys = {}
            for fr = 0, math.ceil(frames) do
              local nv = vis[fr + 1]
              keys[#keys + 1] = { fr, vis[fr] * val(fr), (nv ~= nil and nv ~= vis[fr]) and 0x01 or 0x02 } -- a visibility edge holds (CON), the rest interpolates (LIN)
            end
            local rec = { joint = g, channel = 6 + axis, vfmt = 0x00, sfmt = 0x00, start = 0, bytes = M.encodeOps15(keys), branch15 = true }
            if t then for k, v in pairs(rec) do t[k] = v end else clip.tracks[#clip.tracks + 1] = rec end
            n = n + 1
          end
        end
      end
    end
  end
  -- xd33c: a clip with NO BRANCH track for a BRANCH joint that is HIDDEN in the data (JObj flags 0x10) keeps it hidden
  -- (the game's HIDDEN flag starts set and only a BRANCH key changes it); before, the decoded joint drew at its rest scale
  -- in those clips (darklugia_0100 j35's flare quad in its 148 other clips). M.KEEP_HIDDEN33 = false = the r16 rule.
  if M.KEEP_HIDDEN33 ~= false then
    for ci in ipairs(set.anims or {}) do
      local clip, has = byK[ci], hasBy33[ci]
      if clip and has then
        for idx in pairs(seen33) do
          local j, g = list[idx], idx + (base or 0)
          if not has[idx] and j and g <= (jointCount or math.huge) and floor(dat:u32(j + 4) / 0x10) % 2 == 1 then
            local own = {}
            for _, t in ipairs(clip.tracks or {}) do if t.joint == g and t.channel >= 7 and t.channel <= 9 then own[t.channel] = t end end
            for axis = 1, 3 do
              local rec = { joint = g, channel = 6 + axis, vfmt = 0x00, sfmt = 0x00, start = 0, bytes = M.encodeOps15({ { 0, 0, 0x01 } }), branch15 = true }
              local t = own[6 + axis]
              if t then for k, v in pairs(rec) do t[k] = v end else clip.tracks[#clip.tracks + 1] = rec end
              n = n + 1
            end
          end
        end
      end
    end
  end
  M.stats.char15 = (M.stats.char15 or 0) + n
  return n
end

return M
