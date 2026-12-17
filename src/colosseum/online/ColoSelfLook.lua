-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- MY LOOK ON WES HIMSELF (online round 7, optional: COLOSSEUM OPTIONS > WES
-- WEARS, default HIS OWN). The other players already see the look on this
-- player's ghost; with the option on, the field draws Wes in it too: the
-- look's model (a disc person, ColoLook) dressed in its per-part colours
-- (ColoLookParts, as the ghosts are), standing where Wes stands, facing his
-- way, playing the same role (idle / walk / run) from its own clips.
--
-- How: the field's player actor (Field:loadRoom makes a new one per room) has
-- its draw wrapped per instance; nothing in the field changes - collision,
-- radius, the camera, scripts still use Wes. A scene that hides the player
-- (native 50) hides the look with him; an event room (a ride) and battles
-- draw their own Wes. No game data in this file.

local M = {}
M.stats = { built = 0, drawn = 0 }

local function Look() return require("src.colosseum.online.ColoLook") end
local function on()
  local ok, v = pcall(function() return require("src.ui.online.colosseum.ColoOnlineOptions").selfLook() end)
  return ok and v
end

-- the look worth drawing on Wes (nil = the default look: Wes as he is)
function M.wanted()
  if not on() then return nil end
  local saved = Look().saved()
  if not saved then return nil end
  local look = Look().wire(saved)
  local rowId, tint, parts = Look().resolve(look)
  if (rowId == nil or rowId == Look().PLAYER_ROW) and not tint and not parts then return nil end
  return look, rowId, tint, parts
end

-- the look's actor for this field (rebuilt when the look changes)
function M.actorFor(f, look, rowId, tint, parts)
  local sig = Look().signature(look)
  local st = f._selfLook7
  if st and st.sig == sig and st.models == f.models then return st end
  local row = f.character and f:character(rowId or Look().PLAYER_ROW)
  local rec = row and row.name and f.modelRec and f:modelRec(row.name, "field_common")
  if not (rec and rec.anim) then f._selfLook7 = { sig = sig, models = f.models }; return f._selfLook7 end
  local A = require("src.colosseum.field.FieldActor")
  local okM, m0 = pcall(A.model, f, rec)
  if not (okM and m0 and m0.mesh) then f._selfLook7 = { sig = sig, models = f.models }; return f._selfLook7 end
  local Pr = require("src.colosseum.online.ColoPresence")
  local m, colour = Pr.dressed(f, m0, parts, tint)
  local a = A.new(m, row, 0, 0, 0, 0)
  f._selfLook7 = { sig = sig, models = f.models, actor = a, tint = colour }
  M.stats.built = M.stats.built + 1
  return f._selfLook7
end

-- per frame (ColoOnline's post-update): the player's draw wrapped once, the look's clip stepped
function M.step(f, dt)
  local p = f and f.player
  if not p then return end
  if p._selfLook7 == nil then
    p._selfLook7 = true
    local orig = p.draw
    p.draw = function(self, vp, view, opts)
      local st = f._selfLook7
      local a = st and st.active and st.actor
      if not a then return orig(self, vp, view, opts) end
      a.x, a.y, a.z, a.facing = self.x, self.y, self.z, self.facing
      local g = love.graphics
      local c = st.tint
      if c then g.setColor(c[1], c[2], c[3], 1) end
      local ok, r = pcall(a.draw, a, vp, view, opts)
      g.setColor(1, 1, 1, 1)
      M.stats.drawn = M.stats.drawn + 1
      self.poseMs = a.poseMs
      if not ok then return orig(self, vp, view, opts) end
      return r
    end
  end
  local look, rowId, tint, parts = M.wanted()
  if not look then
    if f._selfLook7 then f._selfLook7.active = false end
    return
  end
  local st = M.actorFor(f, look, rowId, tint, parts)
  st.active = st.actor ~= nil
  if st.actor then
    st.actor:setRole(p.role or "idle")
    st.actor.rate = p.rate or 1
    st.actor:update(dt or 0)
  end
end

return M
