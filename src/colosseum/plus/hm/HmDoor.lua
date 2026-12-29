-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8: THE GAME'S OWN DOOR on a + door (user decision G10, COLOSSEUM_PLUS.md 16.2:
-- "gyms are real walk-in buildings ... the disc's door animation, sound and room change").
--
-- A + door (overlay or + room `doors` entry) may carry `look = { room = "<disc room>", set = n, x, y, z, f }`:
-- the door model of that disc room's prop set n (one of the room's animated door panels, BY REFERENCE: the
-- player's cache file) is stood at (x, y, z) turned by f degrees, and it behaves as the game's doors do
-- (field/Door23 + models/PropAnim, read from start.dol): Wes coming near plays its open clip and the
-- door sound 0x44 (PropAnim's id for a kind-1 door row), walking away plays the close clip and the
-- same sound; stepping onto the door's warp circle runs the field's own room change (PlusField:warp:
-- the events fade, the next room's entry). Nothing of the disc's door TABLE or flags is touched.
--
-- The model's joints carry its own room placement, so the actor is put at T = target - Ry(f) * c (c =
-- the prop's centre in its own room): the panel turns about its own centre.

local M = {}
M.OPEN_R, M.CLOSE_R = 26, 34   -- the game's come-near plane is the doorway itself; round 8's radius (RECONSTRUCTED)
M.SOUND = 0x44
M.stats = { made = 0, opened = 0, closed = 0, sounds = 0, missing = 0 }

-- the prop record (index) of a disc room's set
function M.propRec(f, room, set)
  for _, r in ipairs(f.rooms or {}) do
    if r.name == room and not r.plusRoom then
      for _, p in ipairs(r.props or {}) do if p.set == set and p.file and p.anim then return p end end
    end
  end
  return nil
end

-- pure: the actor origin for a prop centred at c to stand at t turned by deg
function M.origin(c, t, deg)
  local r = math.rad(deg or 0)
  local cs, sn = math.cos(r), math.sin(r)
  return t[1] - (cs * c[1] + sn * c[3]), t[2] - c[2], t[3] - (-sn * c[1] + cs * c[3])
end

local function sound(f)
  M.stats.sounds = M.stats.sounds + 1
  pcall(function() require("src.colosseum.ColosseumAudio").play(M.SOUND, f and f.cache) end)
end

-- (re)build the door actors of this room: st = { rec, list = { { a, def } } }
function M.build(session, f, doors)
  local P = f.props
  if not P then return nil end
  local Actor = require("src.colosseum.field.FieldActor")
  local st = { rec = f.rec, list = {}, P = P, listRef = P.list }
  for _, d in ipairs(doors or {}) do
    local lk = d.look
    if type(lk) == "table" and lk.room and lk.set then
      local pr = M.propRec(f, lk.room, lk.set)
      if pr then
        local m = Actor.model(f, pr)
        if m and m.mesh then
          local c = pr.center or { 0, 0, 0 }
          if pr.bmin and pr.bmax then c = { (pr.bmin[1] + pr.bmax[1]) / 2, pr.bmin[2], (pr.bmin[3] + pr.bmax[3]) / 2 } end
          local x, y, z = M.origin(c, { lk.x or d.x, lk.y or d.y or 0, lk.z or d.z }, lk.f or 0)
          local a = Actor.new(m, nil, x, y, z, lk.f or 0)
          -- a door whose condition does not hold is not drawn (FieldProps draws every actor of its list)
          local draw = a.draw
          a.draw = function(self, ...) if self.hidden then return 0 end return draw(self, ...) end
          a.clip, a.clipIx, a.frame, a.role = false, nil, 0, "prop"
          a.prop, a.state, a.plusDoor = pr, "closed", d.id
          pcall(function() local DP = require("src.colosseum.models.DoorPose15"); DP.close(a, DP.rowFor(f, lk.room, lk.set)) end) -- models r15: shut in the game's closed pose (its door row's close clip held at its end), not the bind pose
          P.list[#P.list + 1] = a
          st.list[#st.list + 1] = { a = a, def = d, px = lk.x or d.x, py = lk.y or d.y or 0, pz = lk.z or d.z }
          M.stats.made = M.stats.made + 1
        end
      else M.stats.missing = M.stats.missing + 1 end
    end
  end
  pcall(function() require("src.colosseum.plus.polish.DoorHall").attach(session, f, st) end) -- cpdoor1: a lit hall behind each panel, the leaf set inside the opening (polish/DoorHall)
  return st
end

function M.remove(st)
  if not (st and st.P) then return end
  local keep = {}
  for _, a in ipairs(st.P.list) do if not a.plusDoor then keep[#keep + 1] = a end end
  for i = #st.P.list, 1, -1 do st.P.list[i] = nil end
  for i, a in ipairs(keep) do st.P.list[i] = a end
end

-- FIX-PLUS r2: a panel the walk-in (polish/DoorStepB) is holding open - it stops Wes 34 u from the WARP, which is past
-- CLOSE_R from the panel: without this the panel shut again while he stood waiting for it
function M.heldByStep(a)
  local DS = package.loaded["src.colosseum.plus.polish.DoorStepB"]
  return DS ~= nil and DS.state ~= nil and DS.state.a == a
end

-- cpmap1 (user's film: the closed great door of the league lobby and the Battle Hall's arena door showed an empty BLACK
-- opening): a door of an assembled + room whose `when` does not hold stands in its doorway SHUT (its own bronze / steel
-- leaves, polish/DoorHall), solid as a locked building door, and opens once it is allowed. Not where another door shares
-- the panel's place (that one is there), not for `look.gone = true`, and not for the game's glass panes (the GLASS
-- LABYRINTH stands its own shut panes there).
M.SHUT = true
function M.keepsShut(st, e, cond)
  if not (M.SHUT and e and e.leaves and e.def.look.gone ~= true and st and st.rec and st.rec.plusRoom) then return false end
  for _, o in ipairs(st.list) do
    if o ~= e and math.abs(o.px - e.px) < 3 and math.abs(o.pz - e.pz) < 3 and math.abs((o.py or 0) - (e.py or 0)) < 10 then
      if cond == nil or cond(o.def.when) then return false end
      if o.leaves then return e == M.firstAt(st, e) end  -- (both locked: one pair of leaves)
    end
  end
  return true
end
function M.firstAt(st, e)
  for _, o in ipairs(st.list) do if o.leaves and math.abs(o.px - e.px) < 3 and math.abs(o.pz - e.pz) < 3 and math.abs((o.py or 0) - (e.py or 0)) < 10 then return o end end
end

-- per frame (PlusField): build on a room change, open / close by Wes's distance
M.state = nil
function M.update(session, f, set, cond)
  local st = M.state
  -- (a new room, or the prop list replaced - an assembled room clears its base room's props: build again)
  if st and (not f or st.rec ~= f.rec or st.P ~= f.props or (f.props and f.props.list ~= st.listRef)) then M.remove(st); M.state = nil; st = nil end
  if not (f and f.player and f.props) then return end
  if not st then
    local any = false
    for _, d in ipairs(set and set.doors or {}) do if d.look then any = true end end
    if not any then return end
    st = M.build(session, f, set.doors)
    M.state = st
    if not st then return end
  end
  local p = f.player
  local P = f.props
  for _, e in ipairs(st.list) do
    local a, d = e.a, e.def
    local shown = (cond == nil) or cond(d.when)
    -- round 10: a building's door (an asset-library building, `_bld`) stays on its wall while locked - shut, it
    -- never opens (PlusField says why: the locked gym's lines); other doors still appear with their condition
    local shut = not shown and (d._bld or M.keepsShut(st, e, cond)) -- cpmap1: + a room's own gated doors with our leaves
    a.hidden = not shown and not shut -- cpmap1 (was not d._bld)
    local ciOpen, ciClose = 1, 2
    if a.doorRow then local DP = require("src.colosseum.models.DoorPose15"); ciOpen, ciClose = DP.clipIx(a.doorRow, "open"), DP.clipIx(a.doorRow, "close") end -- models r15: the row's own clips
    if shut and (a.state == "open" or a.state == "opening") then a.state = "closing"; P:play(a, ciClose, "closed"); M.stats.closed = M.stats.closed + 1 end
    if shut then pcall(require("src.colosseum.plus.hm.DoorShut80").hold, f, e, d) end -- r80: a locked building door is solid (hm/DoorShut80)
    if shown then
      local dx, dz = p.x - e.px, p.z - e.pz
      local dist = math.sqrt(dx * dx + dz * dz)
      local DH = package.loaded["src.colosseum.plus.polish.DoorHall"] -- cpdoor1
      if DH and DH.holdShut(e, p) then dist = (dist < M.CLOSE_R + 1) and M.CLOSE_R + 1 or dist elseif DH and DH.holdOpen(a) then dist = math.min(dist, M.OPEN_R) end -- cpdoor1: it shuts behind Wes as he comes out (until he leaves or turns back to it), and stays open while he walks through
      if dist <= M.OPEN_R and math.abs(p.y - e.py) < 30 and a.state ~= "open" and a.state ~= "opening" then
        a.state = "opening"
        P:play(a, ciOpen, "open")
        sound(f)
        M.stats.opened = M.stats.opened + 1
      elseif dist > M.CLOSE_R and (a.state == "open" or a.state == "opening") and not M.heldByStep(a) then -- FIX-PLUS r2: not while the walk-in holds it
        a.state = "closing"
        P:play(a, ciClose, "closed")
        sound(f)
        M.stats.closed = M.stats.closed + 1
      end
    end
  end
end

return M
