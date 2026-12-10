-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 104: THE ZELDA FOLLOWER ACROSS ROOM CHANGES (zeldaFollower.c, game.c).
--
-- Checked against the decomp (round 104, the user's "followers look the
-- wrong way"): ZeldaFollower.lua's facing is right -- the history keeps
-- gPlayerEntity.animationState (0 up, 2 right, 4 down, 6 left), the
-- animation is (walking 4 / standing 0) + state >> 1 and the sheet's own
-- frames carry the left / right flips; the 24 px (CalcDistance >> 4) push
-- and the 30-frame hold are the cartridge's. What was not:
--
--   * A fade room change (GameMain_InitRoom -> InitializeEntities ->
--     CreateZeldaFollower, npc5.c) makes a NEW follower: ZeldaFollower's
--     action 0 sets animationState 4 (facing down) and sub_08068578 fills
--     the history on Link with that state. The port kept the old follower
--     and refilled her with her last facing (she came out of a door looking
--     the way she went in).
--   * A scroll into the next room of the area (GameMain_ChangeRoom, no
--     InitializeEntities) keeps the ENT_PERSIST follower and her history in
--     the area's coordinates: she walks on through the edge behind Link. The
--     port put her on Link (refilled) after every scroll.
--
-- Ported: ZF.ensure is wrapped. A scroll (tr.exit.scroll, Field:
-- transitionSwitch) moves the history by Link's jump between the two rooms'
-- local coordinates (the port keeps room-local pixels; the cartridge adds
-- gRoomControls.origin) and keeps her animation; any other room change is
-- CreateZeldaFollower: state 4, a fresh history on Link, the animation
-- picked again (no hold). Guard ZF.follow104Installed. No game data here.

local M = {}

local ZF = require("src.zelda.tmc.ZeldaFollower")
local Field = require("src.zelda.tmc.Field")

M.NEW_STATE = 4   -- ZeldaFollower action 0: super->animationState = 4

-- the room change about to happen: scroll or not, Link's spot before it
function M.before(f, tr)
  local p = f.player
  f.follow104 = { scroll = tr and tr.exit and tr.exit.scroll and true or false, x = p and p.x, y = p and p.y,
                  area = f.room and f.room.area }
end

function M.ensure(f, ensure0)
  local z0 = f.zeldaFollower
  local pend = f.follow104
  f.follow104 = nil
  local heap = z0 and z0.heap
  local scroll = pend and pend.scroll and z0 and heap and f.room and pend.area == f.room.area
  if scroll then
    -- keep her history (moved into the new room's coordinates) and her animation
    local p = f.player
    local dx, dy = math.floor(p.x) - math.floor(pend.x or p.x), math.floor(p.y) - math.floor(pend.y or p.y)
    local zx, zy, st = z0.x, z0.y, z0.animationState
    local z = ensure0(f)
    if z ~= z0 then return z end
    for _, e in ipairs(heap) do e.x, e.y = e.x + dx, e.y + dy end
    z.heap = heap
    z.x, z.y, z.animationState = zx + dx, zy + dy, st
    z.carried104 = (z.carried104 or 0) + 1
    return z
  end
  if z0 then
    -- CreateZeldaFollower: a new follower, facing down, history on Link
    z0.animationState = M.NEW_STATE
    z0.animIndexWant, z0.hold = nil, 0
  end
  local z = ensure0(f)
  if z then z.created104 = (z.created104 or 0) + 1 end
  return z
end

if not ZF.follow104Installed then
  ZF.follow104Installed = true
  local ensure0 = ZF.ensure
  function ZF.ensure(f) return M.ensure(f, ensure0) end
  local ts0 = Field.transitionSwitch
  function Field:transitionSwitch(tr, ...)
    M.before(self, tr)
    return ts0(self, tr, ...)
  end
end

return M
