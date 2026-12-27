-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE FOLLOWER / PARTNER CHARACTERS (XD-PLAYTHRU-2, -- xdplay2). Installed from Xd6Field after XdPlay1.
-- Env XDPLAY2=0 = before (the port had no actor for them: every native on them was dropped, so JOVI never stood
-- in S3_labo_1F and her talk could not fire on foot).
-- FROM CODE (start.dol USA):
--   * The GIRI group 0 characters are the game's own: index 0x64 = the player, 0x65 / 0x68 / 0x69 = the follower /
--     partners. 0x80151C90 makes all four at every floor load with 0x8029E818 (group 0, index, model file):
--     0x64 the player's model, 0x65 file 0x16C70400, 0x68 0x195B0400, 0x69 0x19540400 (the character table rows
--     whose file ids are 0x16C7 / 0x195B / 0x1954). They stand hidden until a script shows them (35.16), exactly
--     like a REL row: S3_labo_1F's preprocess shows 0x65 (JOVI), places her (35.29 / 35.31) and clears bit 1 of
--     her +0x10 word (35.41 (1)) so the talk test answers for her.
--   * Their REL-like rows are not in any room REL: 0x80122768 (group 0) answers 0x80446F90 + 0x00 / 0x24 / 0x48
--     for 0x65 / 0x69 / 0x68 (a run-time table), anything else 0.
--   * THE TALK: 0x8014FCC8 -> 0x8014FE88 0x8029912C (group, index): for index 0x65 / 0x68 / 0x69 the function is
--     the ROOM SCRIPT's function NAMED "talk_follower" (0x8023AACC (room script, string 0x802FAED8)); everyone
--     else the REL row's +0x14. 0x8012A0AC then runs it with the character as its argument (S3_labo_1F
--     talk_follower uses its parameter 1 as the speaker: "Hi, big brother!").
-- PORT: a per-room record per follower takes the natives; a shown one gets a field actor (Field.placeNpcs) that the
-- talk test (XdPlay1.pickNpc) sees, and its talk runs talk_follower with the follower's character value.
-- No game data here (file ids are start.dol constants; the models come from the user's cache).

local M = { ON = os.getenv("XDPLAY2") ~= "0" }
M.FILES = { [0x65] = 0x16C7, [0x68] = 0x195B, [0x69] = 0x1954 } -- 0x80151CA4 .. 0x80151CDC
M.TALK = "talk_follower"                                        -- string 0x802FAED8
M.stats = { shown = 0, talks = 0, natives = 0 }

-- (pure) is this GIRI entry a follower / partner? -> its index
function M.followerIndex(g)
  if g and g.group == 0 and M.FILES[g.index] then return g.index end
  return nil
end

-- (pure) the character id of a follower's model in the index' characters (by disc file id)
function M.charOf(characters, index)
  local fid = M.FILES[index]
  if not fid then return nil end
  for id, row in pairs(characters or {}) do
    if type(row) == "table" and row.file == fid then return id, row end
  end
  return nil
end

-- (pure) the GIRI key of group 0 / index in a script's table
function M.giriKey(giri, index)
  for k, g in pairs(giri or {}) do if g.group == 0 and g.index == index then return k end end
  return nil
end

-- the room's follower record (created on first use)
function M.rec(s, index)
  s.follow2 = s.follow2 or {}
  local r = s.follow2[index]
  if not r then
    r = { index = index, follower2 = index, shown = false, x = 0, y = 0, z = 0, facing = 0, word20 = 0 }
    s.follow2[index] = r
  end
  return r
end

local function isXd(s) return M.XS ~= nil and s ~= nil and getmetatable(s) == M.XS end

-- the follower's field actor the natives act on (made on first use, like 0x80151C90 makes it at the load; it stands
-- in the character list only while shown). nil when its model is not in the cache (the natives then drop, as before)
local function target(s, r)
  if not r.actor and s.f then pcall(M.actorFor, s.f, r) end
  return r.actor
end

-- (pure) a HIDDEN follower's pending walk / turn / one-shot clip lands at once (no frame moves it)
function M.settle(r)
  local a = r.actor
  if r.shown or not a then return end
  local mv = a.move
  if mv then a.x, a.z = mv.x or a.x, mv.z or a.z; if mv.y then a.y = mv.y end end
  if a.turnTo then a.facing = a.turnTo end
  a.move, a.path, a.turnTo = nil, nil, nil
  if a.oneShot then a.oneShotDone = true end
end

-- the follower's actor (tests may replace M.newActor)
function M.actorFor(f, r)
  if r.actor then return r.actor end
  local a = M.newActor(f, r)
  if not a then return nil end
  a.word20 = a.word20 or r.word20
  a.follower2 = r.index
  a.source = a.source or { s = 0 }
  r.actor = a
  M.stats.shown = M.stats.shown + 1
  return a
end

function M.newActor(f, r)
  local chars = f.index and f.index.characters
  local id, row = M.charOf(chars, r.index)
  if not id then return nil end
  local crow = f.character and f:character(id) or row
  local rec = f.modelRec and (f:modelRec(crow.name or row.name, f.rec and f.rec.archive) or f:modelRec(crow.name or row.name, "people_archive"))
  if not rec then return nil end
  local Actor = require("src.colosseum.field.FieldActor")
  local okM, m = pcall(Actor.model, f, rec)
  if not (okM and m and m.mesh) then return nil end
  local a = Actor.new(m, crow, r.x, r.y, r.z, r.facing or 0)
  local FC = require("src.colosseum.field.FieldCollision")
  local y = f.coll and f.coll:floorAt(a.x, a.z, a.y + FC.STEP, FC.STEP * 2)
  if y and math.abs(y - a.y) < FC.STEP * 2 then a.y = y end
  return a
end

-- xdplay3: 35.70 (file) on a follower: the character row with that disc file (index.characters, or XD's own row 1
-- kept as index.xdRow1 - JOVI's 0x16C8 is that row) gives the follower's actor its model (FieldActor.model, as
-- Xd20Story.applyModels does for REL rows). XDPLAY3=0 = before (the native was dropped on followers).
M.SWAP = os.getenv("XDPLAY3") ~= "0"
M.stats.swaps = 0
function M.swap(f, r, fid)
  if not (f and r and fid) then return false end
  local X20 = require("src.xd.Xd20Story")
  local _, crow = X20.charByFile(f.index and f.index.characters, fid, f.index and f.index.xdRow1)
  if not (crow and crow.name) then return false end
  r.model3 = crow.name
  local a = r.actor
  if not a or (a.m and a.m.rec and a.m.rec.name == crow.name) then return true end
  local rec = f.modelRec and (f:modelRec(crow.name, f.rec and f.rec.archive) or f:modelRec(crow.name, "people_archive"))
  if not rec then return false end
  local Actor = require("src.colosseum.field.FieldActor")
  local okM, m = pcall(Actor.model, f, rec)
  if not (okM and m and m.mesh) then return false end
  a.m, a.clip, a.clipIx, a.role = m, nil, nil, nil
  pcall(function() a:setRole("idle") end)
  M.stats.swaps = M.stats.swaps + 1
  return true
end

function M.install(XS)
  M.XS = XS
  if XS._xdplay2 then return end
  XS._xdplay2 = true
  local VM = require("src.xd.XdScriptVM")
  local T = require("src.xd.XdScriptCode").T

  local oA = XS.actorOf
  XS.actorOf = function(s, v)
    local a, kind, row = oA(s, v)
    if a or not M.ON or not v or type(v.v) ~= "number" or v.v < 0 then return a, kind, row end
    local g = s.sc and s.sc.giri and s.sc.giri[v.v]
    local ix = M.followerIndex(g)
    if not ix then return a, kind, row end
    local fa = target(s, M.rec(s, ix))
    if not fa then return a, kind, row end
    return fa, "follower", nil
  end

  -- a HIDDEN follower has no actor to walk / turn: its moves land at once (else 35.39 / 35.20 waits on it would
  -- hold the scene for the wait cap - before this module they returned at once, the native having no receiver)
  local oS = XS.step
  XS.step = function(s, ...)
    local r = oS(s, ...)
    if M.ON and s.follow2 then for _, fr in pairs(s.follow2) do pcall(M.settle, fr) end end
    return r
  end

  local oL = XS.loadRoom
  XS.loadRoom = function(s, ...)
    s.follow2 = nil -- every floor load makes them again (0x80151C90), hidden
    return oL(s, ...)
  end

  local oN = XS.natives
  XS.natives = function(s)
    local nat = oN(s)
    local c35 = nat[35]
    local o16 = c35 and c35[16]
    if o16 then
      c35[16] = function(vm, th, n)
        if M.ON then
          local a, kind = s:actorOf(n.recv)
          if kind == "follower" and a then
            local r = M.rec(s, a.follower2)
            local on = n.top(1) and type(n.top(1).v) == "number" and n.top(1).v ~= 0
            M.stats.natives = M.stats.natives + 1
            if r.shown ~= on then
              r.shown = on
              s.visChanged = true
            end
            return 0
          end
        end
        return o16(vm, th, n)
      end
    end
    local o70 = c35 and c35[70] -- xdplay3: 35.70 (file) on a follower swaps its model (S3_labo_1F talk_follower:
    if o70 and M.SWAP then       -- JOVI 0x16C8 = XD's row 1); kept on the record until the next floor load
      c35[70] = function(vm, th, n)
        if M.ON then
          local a, kind = s:actorOf(n.recv)
          if kind == "follower" and a then
            local v = n.top and n.top(1)
            local fid = v and type(v.v) == "number" and math.floor(v.v / 65536) or nil
            pcall(M.swap, s.f, M.rec(s, a.follower2), fid)
            M.stats.natives = M.stats.natives + 1
            return 0
          end
        end
        return o70(vm, th, n)
      end
    end
    return nat
  end

  -- the talk: talk_follower by name, the follower as its argument
  local oF = XS.talkFn
  XS.talkFn = function(s, n)
    if M.ON and n and n.follower2 and s.sc then
      for _, fn in ipairs(s.sc.funcs or {}) do if fn.name == M.TALK then return fn end end
      return nil
    end
    return oF(s, n)
  end
  local oT = XS.talkTo
  XS.talkTo = function(s, n)
    if not (M.ON and n and n.follower2) then return oT(s, n) end
    local fn = s:talkFn(n)
    local k = fn and M.giriKey(s.sc.giri, n.follower2)
    if not k then return false end
    n.homeFacing = n.homeFacing or n.facing
    s.talkNpc = n
    s.talk = s.vm:spawn(fn.at, { VM.V(T.CHARACTER, k) })
    if s.talk then s.talk.tag = "talk" end
    s.stats.talks = s.stats.talks + 1
    M.stats.talks = M.stats.talks + 1
    s:step()
    return s.talk ~= nil
  end

  -- the field's character list: the shown followers stand with the REL rows
  local okF, Fld = pcall(require, "src.colosseum.field.Field")
  if okF and type(Fld) == "table" and not Fld._xdplay2 then
    Fld._xdplay2 = true
    local oP = Fld.placeNpcs
    Fld.placeNpcs = function(f, ...)
      local r = oP(f, ...)
      local s = f.scripts
      if M.ON and isXd(s) and s.follow2 then
        for _, ix in ipairs({ 0x65, 0x68, 0x69 }) do
          local fr = s.follow2[ix]
          if fr and fr.shown then
            local okA, a = pcall(M.actorFor, f, fr)
            if okA and a then f.npcs[#f.npcs + 1] = a end
          end
        end
      end
      return r
    end
  end
end

function M.hudLine()
  local t = M.stats
  return ("xdplay2: followers shown %d natives %d talks %d"):format(t.shown, t.natives, t.talks)
end

return M
