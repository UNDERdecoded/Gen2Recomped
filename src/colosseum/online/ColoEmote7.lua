-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- EMOTES IN THE GAME'S OWN WAY (online round 7). The disc has ONE reaction
-- balloon in the field's common archive: `bikkuri00` (field_common, a small
-- "!" model standing over a person's head, its own 24-frame clip - the
-- game's surprise mark). The world's "!" emote (WorldProtocol.EMOTES) shows
-- it, played from the model's own clip, over the player who sent it - the
-- other players (ghosts) and Wes himself (his own emote comes back in the
-- world's member list). The other emotes (? / heart / note / ... / smile)
-- have no balloon on the disc: they keep round 1's bubble (ColoOnline's
-- tags). RECONSTRUCTED: the balloon turned to face the camera, its time on
-- screen (M.SECONDS), where it is used for the other players (the game shows
-- it when a trainer spots Wes; the script native that places it was not
-- read). No game data in this file (the model's name is a file name).

local M = {}
M.MODEL = "bikkuri00"
M.ARCHIVE = "field_common"
M.SECONDS = 1.6
M.GAP = 2 -- the gap over the head (RECONSTRUCTED)
M.FACING_ADD = 0 -- degrees added to the camera bearing (the model's front)
M.stats = { drawn = 0 }

local function CW() return require("src.colosseum.online.ColoWorld") end

-- the balloon's actor for this field (false when the cache has no such model)
function M.actor(f)
  if f._bikkuri7 ~= nil and f._bikkuri7m == f.models then return f._bikkuri7 or nil end
  f._bikkuri7m = f.models
  local rec = f.modelRec and f:modelRec(M.MODEL, M.ARCHIVE)
  if not rec then f._bikkuri7 = false return nil end
  local A = require("src.colosseum.field.FieldActor")
  local okM, m = pcall(A.model, f, rec)
  if not (okM and m and m.mesh) then f._bikkuri7 = false return nil end
  local a = A.new(m, nil, 0, 0, 0, 0)
  a.clip = A.clip(m, 1)
  f._bikkuri7 = a
  return a
end

-- who shows the "!" now: { { x, y, z, height, age } } (ghosts, and Wes)
function M.showing(f, client)
  local out = {}
  local t = client and client.now and client:now() or nil
  if not t then return out end
  local Pr = require("src.colosseum.online.ColoPresence")
  for _, g in pairs(Pr.ghosts(f)) do
    local e = g.emote
    if e and e.e == "!" and t - (e.at or 0) < M.SECONDS and g.actor and not g.onRide then
      out[#out + 1] = { x = g.actor.x, y = g.actor.y, z = g.actor.z, height = g.actor.height, age = t - (e.at or 0) }
    end
  end
  local me = client.you and client.members and client.members[client.you]
  local e = me and me.emote
  local p = f.player
  if e and e.e == "!" and p and not f.playerHidden and t - (e.at or 0) < M.SECONDS then
    out[#out + 1] = { x = p.x, y = p.y, z = p.z, height = p.height, age = t - (e.at or 0) }
  end
  return out
end

-- in the field's 3D pass (ColoPresence.draw3d calls it)
function M.draw3d(f, vp, view, opts)
  local c = CW().client()
  if not (c and c.state == "in") then return end
  local list = M.showing(f, c)
  if #list == 0 then return end
  local a = M.actor(f)
  if not a then return end
  local facing = math.deg(f.camYaw or 0) + M.FACING_ADD
  for _, s in ipairs(list) do
    -- the model's own bottom (its record's bounds) put M.GAP over the person's head
    local base = a.m and a.m.rec and a.m.rec.bmin and a.m.rec.bmin[2] or 0
    a.x, a.y, a.z = s.x, s.y + (s.height or 17) + M.GAP - base, s.z
    a.facing = facing
    a.frame = M.HOLD or math.min((a.clip and a.clip.frames or 1) - 0.001, s.age * 60)
    love.graphics.setColor(1, 1, 1, 1)
    if pcall(a.draw, a, vp, view, opts) then M.stats.drawn = M.stats.drawn + 1 end
  end
end

return M
