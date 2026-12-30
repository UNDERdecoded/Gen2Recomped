-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND-11 SCENE NATIVES, for field/FieldScripts (installed after round 8's):
--
--   3 (fn, a, b, c, d, e)  start a thread on a script function (fn =
--                    0x0100xxxx the room script's function xxxx, 0x0596xxxx
--                    the common script's); its locals 0-4 = a..e; returns a
--                    handle (Phenac mayor's scene: two at once, then 6 on each)
--   6 (handle)       wait until that thread has ended
--   127 (x, y, z)    stores a point in the current room's record (the code:
--                    the room table's +8..+0x10 floats; what reads it is
--                    unknown) - kept per room, no effect here
--   211 ()           picks a value from story flags (the code returns 11 / 12
--                    by flags 0xADA / 0xA0F / ...: a music choice) - counted
--
-- The handles are the VM's thread ids (never 0).

local VM = require("src.colosseum.ScriptVM")
local H = require("src.colosseum.ScriptNatives").HANDLED

local S11 = {}
S11.ROOM_REF, S11.COMMON_REF = 0x0100, 0x0596

local function num(v) return type(v) == "number" and v or 0 end

function S11.install(scripts, t)
  local stats = { calls = {}, spawned = 0, joined = 0 }
  scripts.s11 = stats
  scripts.roomPoints = scripts.roomPoints or {}
  local function h(n, fn)
    t[n] = function(vm, th, a, recv)
      stats.calls[n] = (stats.calls[n] or 0) + 1
      return fn(vm, th, a, recv)
    end
    H[n] = true
  end
  local byId = setmetatable({}, { __mode = "v" })
  h(3, function(vm, th, a)
    local ref = num(a[2])
    local hi, fn = math.floor(ref / 65536), ref % 65536
    if hi ~= S11.ROOM_REF then
      scripts:log(("native 3: function 0x%X not in the room script"):format(ref))
      return 0
    end
    local child = vm:spawn(fn, { [0] = a[3] or 0, [1] = a[4] or 0, [2] = a[5] or 0, [3] = a[6] or 0, [4] = a[7] or 0 },
      { tag = "spawned", data = th.data })
    if not child then return 0 end
    stats.spawned = stats.spawned + 1
    byId[child.id] = child
    return child.id
  end)
  h(6, function(vm, th, a)
    local child = byId[num(a[2])]
    if not child or child.state == "done" then return 0 end
    stats.joins = (stats.joins or 0) + 1
    scripts.joins = scripts.joins or {}
    scripts.joins[#scripts.joins + 1] = { vm = vm, th = th, child = child }
    return VM.block(th, "join")
  end)
  h(127, function(_, _, a)
    local rec = scripts.f and scripts.f.rec
    if rec then scripts.roomPoints[rec.archive] = { num(a[2]), num(a[3]), num(a[4]) } end
    return 0
  end)
  h(211, function() return 0 end)
  -- 217 (k): the gift POKeMON k from native 217's own functions (cache:
  -- ColosseumBattleData, cacheVersion 10); round 8's placeholder without them
  local old217 = t[217]
  h(217, function(vm, th, a, recv)
    local f = scripts.f
    local ok, doc = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_battle.lua")
    local g = ok and type(doc) == "table" and doc.gifts and doc.gifts[num(a[2])]
    local shop = scripts.shop
    if not (g and shop) then return old217 and old217(vm, th, a, recv) or -1 end
    local party = shop.st.party
    if #party >= 6 then return -1 end
    local m = require("src.colosseum.field.FieldParty").member(f, g.species, g.level, g.moves)
    if not m then return old217 and old217(vm, th, a, recv) or -1 end
    m.gift = num(a[2])
    pcall(function() require("src.colosseum.battle.ExpRule2").claim(f.cache:loadLua("data/generated/colosseum_text/common.lua"), m) end) -- exprule2: the gift's own trainer (DUKING ...): boosted EXP, shown in its summary
    party[#party + 1] = m
    shop:save()
    stats.gifts = (stats.gifts or 0) + 1
    return #party - 1
  end)
  -- the joins resolve once their thread has ended (checked every update; the
  -- natives table is built again on a reload: wrap once)
  if scripts.s11wrapped then return end
  scripts.s11wrapped = true
  -- the shown characters' BEHAVIOUR loops (the character row's +0x10, cache
  -- field `b`): a trainer's sight check (169) runs every frame from here
  local afterLoad = scripts.afterLoad
  scripts.afterLoad = function(self)
    afterLoad(self)
    S11.startBehaviours(self)
  end
  local update = scripts.update
  scripts.update = function(self, dt)
    update(self, dt)
    local js = self.joins
    if js and #js > 0 then
      local keep = {}
      for _, j in ipairs(js) do
        if j.child.state == "done" or j.th.state == "done" then
          if j.th.state == "block" and j.vm == self.vm then j.vm:resume(j.th, 0); stats.joined = stats.joined + 1 end
        else keep[#keep + 1] = j end
      end
      self.joins = keep
    end
  end
end

S11.BEHAVIOURS = true -- harnesses / tests: off = round 10 (no behaviour loops)

function S11.startBehaviours(scripts)
  local vm, f = scripts.vm, scripts.f
  local st = scripts.s11
  if not (S11.BEHAVIOURS and vm and f and st) then return 0 end
  local S = getmetatable(scripts) and getmetatable(scripts).__index or {}
  local ROOM, SCOPE = S.ROOM or 0, S.SCOPE or 0
  local n = 0
  for _, a in ipairs(f.npcs or {}) do
    local b = a.source and a.source.b
    if b and math.floor(b / 65536) == S11.ROOM_REF and (vm.h.funcs[b % 65536] or 0) >= 0x18 then
      local th = vm:spawn(b % 65536, { [0] = ROOM, [1] = SCOPE, [2] = (a.row or 1) - 1 }, { tag = "behaviour", data = { npc = a } })
      if th then n = n + 1 end
    end
  end
  st.behaviours = (st.behaviours or 0) + n
  st.lastBehaviours = n
  return n
end

function S11.hudLine(scripts)
  local s = scripts.s11
  if not s then return "" end
  return ("round-11 natives: threads %d joined %d behaviour loops %d"):format(s.spawned, s.joined, s.lastBehaviours or 0)
end

return S11
