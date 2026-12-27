-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 22 (XD-STORY): NO T-POSE IN XD'S SCENES (user bug "the character in xd gale of darkness is showing
-- a t pose in some cutscenes"; installed by Xd22Story).
--   * READ: 35.17 (clip, frame, loop) -> 0x8029DA58 -> 0x8029D950 -> 0x8029DAD4: the character's model gets the
--     clip by its raw index (0x800F2350 (model, clip)), the start frame (0x800F222C) and the loop flag
--     (0x802A3C50). The model's joints are HSD JObjs: a clip drives only the channels it has tracks for; a joint
--     channel with no track in the new clip KEEPS the value the previous motion left (the JObj's SRT is not
--     reset when an animation is attached - only an AObj writes it).
--   * XD's character models carry many clips that animate a few joints only (the face / eyes / a hand: e.g. 2 of
--     63 joints, 13 of 80 - the kit's T-pose audit), and some whose tracks all sit at the bind pose. The port's
--     skeleton (Skeleton:pose) starts every channel from the bind pose and applies the clip's tracks: the body
--     of a character given such a clip by a scene snapped to the T-pose.
--   * PORT: an XD actor's channels the current clip has no track for are held at the values its previous clip
--     left (sampled at the frame it was left), the way the JObjs keep them; a clip whose every track sits at the
--     bind pose (models/ScenePose's test) keeps the previous pose whole (ScenePose, as Colosseum). An actor that
--     never had a body motion (its idle slot is such a clip, or no clip) is given its model's first clip of 30+
--     frames that animates most joints (logged once a model: `xd22 pose: <model> idle fallback`).
-- No game data here.

local M = { ON = true, stats = { switches = 0, merged = 0, held = 0, fallbacks = 0 } }
M.BODY = 0.5 -- a "body" clip drives at least this share of the skeleton's joints
M.MODEL5 = not (os and os.getenv and os.getenv("XDSNAG5_POSE") == "0") -- xdsnag5: drop the held channels when the actor's model changes
M.logged = {}

local function A() return require("src.colosseum.HsdAnim") end

-- (pure) the share of the skeleton's joints a clip has tracks for
function M.share(clip, n)
  if not (clip and clip.tracks) or not n or n <= 0 then return 0 end
  local k = 0
  for _ in pairs(clip.tracks) do k = k + 1 end
  return k / n
end

-- (pure) the channel values a clip gives at a frame, written over `held` (a new table)
function M.sampleInto(held, clip, frame)
  local out = {}
  for ji, chs in pairs(held or {}) do local t = {}; for ch, v in pairs(chs) do t[ch] = v end; out[ji] = t end
  for ji, tracks in pairs(clip and clip.tracks or {}) do
    local t = out[ji] or {}
    out[ji] = t
    for ch, tr in pairs(tracks) do
      local v = A().evaluate(tr.keys, (frame or 0) + (tr.start or 0))
      if v and v == v then t[ch] = v end
    end
  end
  return out
end

-- (pure) the clip with the held channels added as constant tracks where it has none
function M.merge(clip, held)
  if not (clip and held and next(held)) then return clip end
  local tracks, added = {}, 0
  for ji, chs in pairs(clip.tracks or {}) do local t = {}; for ch, tr in pairs(chs) do t[ch] = tr end; tracks[ji] = t end
  local KEY = A().OP_KEY
  for ji, chs in pairs(held) do
    local t = tracks[ji] or {}
    tracks[ji] = t
    for ch, v in pairs(chs) do
      if not t[ch] then t[ch] = { keys = { { 0, v, 0, KEY } }, start = 0 }; added = added + 1 end
    end
  end
  if added == 0 then return clip end
  local m = {}
  for k, v in pairs(clip) do m[k] = v end
  m.tracks, m._xd22merged, m._bindPose = tracks, clip, false
  return m
end

local function skeleton(a) return a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton end

-- the model's body clip for an actor with none (1-based), nil when the model has none
function M.bodyClip(a)
  local FA = require("src.colosseum.field.FieldActor")
  local sk = skeleton(a)
  local n = a.m and a.m.anims and #a.m.anims.clips or 0
  if not sk or n == 0 then return nil end
  local SP = require("src.colosseum.models.ScenePose")
  local best
  for i = 1, n do
    local c = FA.clip(a.m, i)
    if c and (c.frames or 0) >= 30 and M.share(c, sk.n) >= M.BODY and not SP.isBindClip(c, sk) then best = i; break end
  end
  return best
end

-- the clip to draw this frame (nil = the actor's own)
function M.clipFor(a)
  if not (M.ON and a) then return nil end
  if not a.xd22 then -- an actor of the XD field (the player, the partner, the room's characters)
    local f = M.field
    if not f then return nil end
    local mine = a == f.player or a == f.partner
    if not mine then for _, n in ipairs(f.npcs or {}) do if n == a then mine = true; break end end end
    if not mine then return nil end
    a.xd22 = true
  end
  local sk = skeleton(a)
  if not sk then return nil end
  if M.MODEL5 and a._m22 ~= a.m then -- xdsnag5: a new MODEL (35.70 / XdCut9.player70, XdMich1.swapPlayer): the held channels belong to
    -- the old skeleton (joint numbers differ: rinto_1000 60 joints -> rinto_1100 95) - M5_out's Michael close-up showed long red
    -- hair ribbons (rinto_1100 j44/j46/j47/j51 given rinto_1000's held translations, up to 8 units off the head); the game's new
    -- model gets fresh JObjs. Hold state dropped. XDSNAG5_POSE=0 = before.
    if a._m22 ~= nil then M.stats.modelResets = (M.stats.modelResets or 0) + 1 end
    a._m22 = a.m
    a._h22, a._c22, a._c22m, a._f22, a._b22 = nil, nil, nil, nil, nil
    a._spBase, a._spFrame = nil, nil -- models/ScenePose's held clip is the old model's too
  end
  local c = a.clip
  local SP = require("src.colosseum.models.ScenePose")
  -- never a body motion yet: the model's body clip (logged once a model)
  if (not c or (not a._h22 and (M.share(c, sk.n) < M.BODY or SP.isBindClip(c, sk)))) and not a._b22 then
    local ix = M.bodyClip(a)
    a._b22 = ix or false
    if ix then
      local FA = require("src.colosseum.field.FieldActor")
      a._h22 = M.sampleInto(nil, FA.clip(a.m, ix), 0)
      M.stats.fallbacks = M.stats.fallbacks + 1
      local key = tostring(a.m.rec and (a.m.rec.name or a.m.rec.file))
      if not M.logged[key] then
        M.logged[key] = true
        print(("xd22 pose: %s idle fallback clip %d (its clip %s drives %d%% of the joints)"):format(key, ix, tostring(a.clipIx), math.floor(M.share(c, sk.n) * 100)))
      end
    end
  end
  if not c then
    if a._h22 then return M.merge({ frames = 1, tracks = {} }, a._h22) end
    return nil
  end
  if c ~= a._c22 then -- a new clip: the previous one's channels are held where it left them
    if a._c22m then a._h22 = M.sampleInto(a._h22, a._c22m, a._f22) end
    a._c22 = c
    a._c22m = M.merge(c, a._h22)
    M.stats.switches = M.stats.switches + 1
    if a._c22m ~= c then M.stats.merged = M.stats.merged + 1 end
  end
  a._f22 = a.frame
  if a._c22m ~= c then M.stats.held = M.stats.held + 1; return a._c22m end
  return nil
end

function M.install()
  local FA = package.loaded["src.colosseum.field.FieldActor"] or require("src.colosseum.field.FieldActor")
  if type(FA) ~= "table" or FA._xd22pose then return end
  pcall(function() require("src.colosseum.models.ScenePose").install() end)
  FA._xd22pose = true
  local oDraw = FA.draw
  FA.draw = function(self, ...)
    local ok, mc = pcall(M.clipFor, self)
    if not (ok and mc) then return oDraw(self, ...) end
    local c = self.clip
    self.clip = mc
    local okD, r = pcall(oDraw, self, ...)
    self.clip = c
    if not okD then error(r, 0) end
    return r
  end
end

-- mark the XD field's actors (the hold applies to XD only)
function M.mark(f)
  if not f then return end
  M.field = f
  if f.player then f.player.xd22 = true end
  if f.partner then f.partner.xd22 = true end
  for _, a in ipairs(f.npcs or {}) do a.xd22 = true end
end

return M
