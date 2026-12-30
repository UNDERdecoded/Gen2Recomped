-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- GEN 3 VISITORS AS THE DISC'S GBA TRAINERS (online round 9).
--
-- Round 8 showed an Emerald / FireRed player in Pyrite Colosseum's hall as
-- a person from MY LOOK's list (ColoCross8.visitorRow). The disc has its own
-- models for a GBA player: the Battle Mode link trainers "pkx_agb_m_a1" (boy)
-- and "pkx_agb_f_a1" (girl), which round 6's Gen 3 battles already stand on
-- the far side of the stage (ColoGen3Battle.peerModel). Here a visitor ghost
-- is that model, by the cartridge hello's look gender.
--
-- Their clips: the trainer models carry ten clips (frames 10, 30, 35, 30 x4,
-- 15, 30, 30 on the USA disc) and the .pkx motion rows name them (row 0 =
-- idle, 1 = throw, 5 = win, 10 = lose ...). None of the rows is called a
-- walk; a clip is taken as one only when its feet plant and slide back the
-- way a walk cycle does (FieldActor.clipSpeed: the in-place foot speed, the
-- same measure the field uses to pace its people) and it is not one of the
-- battle's actions (rows 1-5 throw / attacks, row 10 lose: the girl's throw
-- steps at 13 u/s). Measured on the USA disc: both models' clip 7 (15
-- frames, motion rows 8 and 9) is the only cycle left, feet ~50 u/s - a run
-- in place, used for walk and run. RECONSTRUCTED: the game never walks a GBA
-- trainer; with no such clip the visitor glides on its idle clip.
--
-- Installed by ColoRound9: ColoPresence.makeGhost is wrapped from outside
-- (after ColoDress8's wrap, so this one runs first); members that are not
-- visitors go to the wrapped chain untouched. V.ENABLED = false brings back
-- round 8's MY LOOK people.

local V = {}

V.ENABLED = true
V.ARCHIVE = { girl = "pkx_agb_f_a1", boy = "pkx_agb_m_a1" }
V.WALK_MIN, V.WALK_MAX = 8, 140   -- in-place foot speeds a walk cycle can have (units / s)

local function FA() return require("src.colosseum.field.FieldActor") end

-- the model record of a GBA trainer (the trainers list of the cache's index)
function V.rec(f, gender)
  local want = V.ARCHIVE[gender == "girl" and "girl" or "boy"]
  local other = want == V.ARCHIVE.girl and V.ARCHIVE.boy or V.ARCHIVE.girl
  local idx = f and f.index
  if type(idx) ~= "table" then return nil end
  local found = {}
  for _, list in ipairs({ idx.trainers or {}, idx.pokemon or {} }) do
    for _, rec in ipairs(list) do
      if type(rec) == "table" and (rec.archive == want or rec.archive == other) and not found[rec.archive] then
        found[rec.archive] = rec
      end
    end
  end
  return found[want] or found[other], found[want] and want or (found[other] and other or nil)
end

-- the .pkx motion rows of an archive (BattleApp.data's pkx table: models[archive].mot)
local pkxCache
function V.info(f, archive)
  if pkxCache == nil then
    pkxCache = false
    -- the battle's own table when a battle already loaded it, else just the .pkx file
    local d = f and type(f._battle18) == "table" and f._battle18.pkx or nil
    if not d then
      local ok, v = pcall(function() return f.cache:loadLua(require("src.colosseum.PkxImport").PATH) end)
      if ok and type(v) == "table" then d = v end
    end
    if type(d) == "table" then pkxCache = d end
  end
  local models = pkxCache and pkxCache.models
  return type(models) == "table" and models[archive] or nil
end

-- 0-based clip numbers { idle, walk, run } for the model, and a note of how
-- they were found. m = FieldActor.model; info = the .pkx row (may be nil)
function V.pick(m, info)
  local n = m and m.anims and m.anims.clips and #m.anims.clips or 0
  if n == 0 then return nil, "no clips" end
  local idle
  local r0 = info and info.mot and info.mot[0]
  if r0 and r0.a and r0.a[1] then idle = r0.a[1] end
  if not idle or idle + 1 > n then idle = FA().roleClip(m, nil, "idle") - 1 end
  local named, action = {}, {}
  for r, row in pairs(info and info.mot or {}) do
    if type(row) == "table" and row.a then
      for _, a in ipairs(row.a) do
        named[a] = true
        -- the battle's own actions (throw / attack rows 1-5, lose row 10) never walk,
        -- even when their feet step (the throw's do)
        if type(r) == "number" and ((r >= 1 and r <= 5) or r == 10) then action[a] = true end
      end
    end
  end
  local best, bestD, speeds = nil, math.huge, {}
  for ci = 1, n do
    local c = m.anims.clips[ci]
    local v = nil
    if ci - 1 ~= idle and not action[ci - 1] and (c.frames or 0) >= 12 then
      local ok, s = pcall(FA().clipSpeed, m, ci)
      if ok then v = s end
    end
    speeds[ci] = v or 0
    if v and v >= V.WALK_MIN and v <= V.WALK_MAX then
      local d = math.abs(v - (FA().DEFAULT_SPEED.walk or 30))
      if d < bestD then best, bestD = ci - 1, d end
    end
  end
  local parts = {}
  for ci = 1, n do parts[#parts + 1] = ("%d:%df%s%s"):format(ci - 1, m.anims.clips[ci].frames or 0,
    speeds[ci] > 0 and ("@" .. math.floor(speeds[ci] + 0.5)) or "", named[ci - 1] and "*" or "") end
  local note = "clips " .. table.concat(parts, " ")
  if best then
    return { idle, best, best }, ("walk = clip %d (feet %.0f u/s); %s"):format(best, speeds[best + 1], note), true
  end
  return { idle, idle, idle }, "no walk cycle (glides on idle clip " .. idle .. "); " .. note, false
end

-- a visitor ghost on a GBA trainer model (nil: not one / no model: the chain decides)
function V.makeGhost(f, pid, member)
  if not (V.ENABLED and type(member) == "table" and member.visitor) then return nil end
  local gender = type(member.origLook) == "table" and member.origLook.gender
    or (type(member.look) == "table" and member.look.gender) or nil
  local rec, archive = V.rec(f, gender)
  if not (rec and rec.anim) then return nil end
  local okM, m = pcall(FA().model, f, rec)
  if not (okM and m and m.mesh) then return nil end
  if m._agb9 == nil then
    local slots, note, walks = V.pick(m, V.info(f, archive))
    m._agb9 = { slots = slots, note = note, walks = walks }
  end
  local Pos = require("src.colosseum.online.ColoPos")
  local Look = require("src.colosseum.online.ColoLook")
  local room, x, z, facing, mv, upper = Pos.decode(member.pos, Pos.bigField(f)) -- cpride1: a road's scaled places
  if not room then return nil end
  local p = f.player
  local y = f._ev34 and p and p.y or Pos.pickFloor(Pos.floors(f.coll, x, z), upper, nil)
    or (f.coll and f.coll:floorAt(x, z, (p and p.y or 0) + 40, 0)) or (p and p.y or 0)
  local crow = { slots = m._agb9.slots or {}, radius = 4, agb = archive }
  local a = FA().new(m, crow, x, y, z, facing)
  a.isGhost = true
  a.archive = archive
  return { pid = pid, actor = a, name = member.name or "?", lookSig = Look.signature(member.look),
           tint = nil, dressed = false, tx = x, tz = z, tf = facing, mv = mv, row = nil, upper = upper,
           lastS = member.pos and member.pos.s, heardAt = love and love.timer and love.timer.getTime() or 0,
           agb = archive, agbNote = m._agb9.note, agbWalks = m._agb9.walks }
end

function V.install()
  local okP, Pr = pcall(require, "src.colosseum.online.ColoPresence")
  if okP and type(Pr) == "table" and not Pr._visitor9 then
    local orig = Pr.makeGhost
    Pr._visitor9 = orig
    Pr.makeGhost = function(f, pid, member, ...)
      local ok, g = pcall(V.makeGhost, f, pid, member)
      if ok and g then return g end
      return orig(f, pid, member, ...)
    end
  end
  -- the visitor copy keeps the cartridge's own look (gender) beside the stand-in MY LOOK one
  local okX, X = pcall(require, "src.colosseum.online.ColoCross8")
  if okX and type(X) == "table" and not X._visitor9 then
    local orig = X.unionMembers
    X._visitor9 = orig
    X.unionMembers = function(f, c, room, ...)
      local out = orig(f, c, room, ...)
      for pid, copy in pairs(out) do
        if copy.visitor and c and c.members and c.members[pid] then copy.origLook = c.members[pid].look end
      end
      return out
    end
  end
end

return V
