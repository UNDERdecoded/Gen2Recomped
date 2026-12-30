-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-CUTSCENES-5 (-- xdcut5): THREE MORE SCENE NATIVES (by scene count: 35.62 x15, 44.21 x14, 35.66 x8).
-- Installed from XdCut1.install after XdCut3. Env XDCUT5=0 = all off (the natives return 0, as unmodelled); per part
-- XDCUT5COLL / XDCUT5PAUSE / XDCUT5LIGHT = 0.
-- FROM CODE (start.dol USA; the character record from 0x802982D8):
--   * 35.62 (bool) = case 0x801C490C -> 0x8029E050: bool forced 0 when the character is hidden (+0x0D, the visibility
--     0x802975B8 / 0x800F7CBC writes), then 0x80297588: +0x0F = bool and, when the character has a collision entry
--     (+0x50 >= 0, made by 0x8029E09C through 0x8011B8C4), 0x8011B804 (entry, bool) = its entry in the field's
--     character collision list (0x30 rows of 0x14 at +0xA00) on / off. = whether the OTHER characters (and the
--     player's step) bump into this one. Returns nothing (0). M5_out agent_battle turns rows 137 / 139 / 141 (the
--     agents and the truck) off around the kidnap and on again after it; elevators, doors, ship scenes likewise.
--   * 35.66 (bool) = case 0x801C49D0 -> 0x802986D4, the result returned: no character -> 0; no route (+0x54 == 0, the
--     35.56 route mode) -> 1; bool 1 -> +0x56 = 1 (if not yet) and 0x802A00CC (char, 1): +0x9C = 1, motion 1 =
--     0x80296D90's table 0x8041A8B0 case 1 = clip 3 looped (the idle), played -> 1; bool 0 -> +0x56 = 0 -> 0.
--     The character's frame update 0x80298998 (and 0x80297B64) runs the route step (0x802989A4: by +0x54) only
--     while +0x56 == 0. = PAUSE / RESUME the character's route (a patrol stands still, in its idle, where it is).
--     M5_out preprocess pauses row 132 at story 90; M2_out / M6_out / D5_factory_1F scenes stop and restart walkers.
--   * 44.21 (i, vec) = case 0x801BB2CC: 0x80294190 (i): i < the room's light count (0x80446F2C +0x5C) -> the light
--     with id (+0x58 base | i) from the light list (0x80105AA4, keyed by +0x0C); i == count -> [r13 - 0x4288];
--     else none; then 0x800EE660 -> 0x80253EB8 (lobj +0x0C): its position object (+0x18, made by 0x80243618 when
--     missing) set to the vector (0x8024375C). = MOVE ROOM LIGHT i. (44.20 (i, kind) -> 0x800EE6D4, 44.22 (i, r, g,
--     b) -> the colour 0x80253F4C (+0x10), 44.23 (i) -> 0x800EE564: the same light list.)
--     PORT: field rooms carry no light sets in the cache (only battle stages: colosseum_lights; the opening's
--     cam_light sets: Xd39Lights), so 44.21 is RECORDED per room (s.lights21[i] = { x, y, z }) and counted, not drawn.
-- PORT: 35.62 off -> the actor is left out of the character pushes (Bits53.listed for scripted walks, Partner74.others
--   for the player's keyed step); 35.66 on -> FieldCutscene.moveActor holds a route walker (its path kept) in its idle
--   until 35.66 (0) (a walk-to move, 35.36..38, still runs; the game's walk-tos are not routes).
-- RECONSTRUCTED: the collision list row's other bits (0x8011B804's +0x10 test) are not read; a room change clears both
--   flags (new actors). No game data here.

local M = { ON = os.getenv("XDCUT5") ~= "0" }
M.COLL = M.ON and os.getenv("XDCUT5COLL") ~= "0"
M.PAUSE = M.ON and os.getenv("XDCUT5PAUSE") ~= "0"
M.LIGHT = M.ON and os.getenv("XDCUT5LIGHT") ~= "0"
M.stats = { coll = 0, collOff = 0, filtered = 0, pause = 0, resume = 0, held = 0, noRoute = 0, light = 0 }

local function argN(n, k)
  local v = n and n.top and n.top(k)
  return v and type(v.v) == "number" and v.v or 0
end
local function argVec(n, k)
  local v = n and n.top and n.top(k)
  if v and type(v.v) == "table" then return { v.v[1] or 0, v.v[2] or 0, v.v[3] or 0 } end
  return nil
end

-- ---- 35.62: the character collision entry ------------------------------------------------------
-- (pure) the flag the code stores: the bool, forced off while the character is hidden (+0x0D)
function M.collFlag(a, b)
  if not a then return nil end
  return (b ~= 0) and not a.hidden
end

-- is this actor left out of the pushes?
function M.collOff(a) return M.COLL and type(a) == "table" and a.coll62 == false end

-- (pure) a push list without the actors 35.62 took out
function M.filter(list)
  if type(list) ~= "table" then return list end
  local out, cut = nil, 0
  for i, n in ipairs(list) do
    if M.collOff(n) then
      if not out then out = {}; for k = 1, i - 1 do out[k] = list[k] end end
      cut = cut + 1
    elseif out then out[#out + 1] = n end
  end
  if cut > 0 then M.stats.filtered = M.stats.filtered + cut end
  return out or list
end

-- ---- 35.66: route pause ------------------------------------------------------------------------
function M.hasRoute(a) return type(a) == "table" and (a.path ~= nil or a.loop56 ~= nil or a.pathLoop ~= nil) end

-- (pure-ish) the native: returns the game's result
function M.pause(a, b)
  if not a then return 0 end
  if not M.hasRoute(a) then M.stats.noRoute = M.stats.noRoute + 1; return 1 end
  if b ~= 0 then
    if not a.pause66 then
      a.pause66 = true
      M.stats.pause = M.stats.pause + 1
      if a.setRole then a.role = nil; pcall(a.setRole, a, "idle") end -- motion 1 = clip 3 looped
    end
    return 1
  end
  if a.pause66 then a.pause66 = nil; M.stats.resume = M.stats.resume + 1 end
  return 0
end

-- FieldCutscene.moveActor: a paused route walker stands (the route step skipped); walk-to moves run
function M.wrapMove(C)
  if not C or C._xdcut5 then return end
  local o = C.moveActor
  if type(o) ~= "function" then return end
  C._xdcut5 = true
  C.moveActor = function(self, a, dt)
    if M.PAUSE and a and a.pause66 and not a.move then
      if not M.hasRoute(a) then a.pause66 = nil
      else
        M.stats.held = M.stats.held + 1
        return
      end
    end
    return o(self, a, dt)
  end
end

-- ---- natives -------------------------------------------------------------------------------------
function M.natives(s, nat)
  if not M.ON then return end
  nat[35] = nat[35] or {}
  local ch = nat[35]
  local function who(n) return s.actorOf and s:actorOf(n.recv) end
  if M.COLL then
    ch[62] = function(_, _, n)
      local a = who(n)
      if a then
        a.coll62 = M.collFlag(a, argN(n, 1))
        M.stats.coll = M.stats.coll + 1
        if a.coll62 == false then M.stats.collOff = M.stats.collOff + 1 end
      end
      return 0
    end
  end
  if M.PAUSE then
    ch[66] = function(_, _, n) M.stats.calls66 = (M.stats.calls66 or 0) + 1; return M.pause(who(n), argN(n, 1)) end
  end
  if M.LIGHT then
    nat[44] = nat[44] or {}
    nat[44][21] = function(_, _, n)
      local i = math.floor(argN(n, 1))
      local p = argVec(n, 2)
      if i >= 0 and p then
        s.lights21 = s.lights21 or {}
        s.lights21[i] = p
        M.stats.light = M.stats.light + 1
      end
      return 0
    end
  end
end

function M.install(XS)
  if XS._xdcut5 then return end
  XS._xdcut5 = true
  local o = XS.natives
  XS.natives = function(s)
    local nat = o(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oL = XS.loadRoom
  if oL then
    XS.loadRoom = function(s, rec)
      s.lights21 = nil -- the room's lights start again
      return oL(s, rec)
    end
  end
  pcall(function() M.wrapMove(require("src.colosseum.field.FieldCutscene")) end)
  pcall(function()
    local B = require("src.colosseum.field.Bits53")
    if not B._xdcut5 then
      B._xdcut5 = true
      local oListed = B.listed
      B.listed = function(scripts, a, f) -- scripted walks: 0x8010FDF8 skips a character whose entry is off
        if M.collOff(a) then M.stats.filtered = M.stats.filtered + 1; return false end
        return oListed(scripts, a, f)
      end
    end
  end)
  pcall(function()
    local P = require("src.colosseum.field.Partner74")
    if not P._xdcut5 and type(P.others) == "function" then
      P._xdcut5 = true
      local oO = P.others
      P.others = function(f, list) return M.filter(oO(f, list)) end -- the player's keyed step (Move33)
    end
  end)
end

function M.hudLine()
  local t = M.stats
  return ("xdcut5: coll %d (off %d, left out %d) 35.66 calls %d pause %d resume %d held %d no-route %d light %d"):format(t.coll, t.collOff, t.filtered, t.calls66 or 0, t.pause, t.resume, t.held, t.noRoute, t.light)
end

return M
