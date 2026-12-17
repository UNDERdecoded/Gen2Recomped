-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 17'S SCRIPT NATIVES, installed by field/FieldScripts.
--
-- 172 (scope, id, vector): FROM THE GAME'S CODE (start.dol 0x8018BDF4):
--   find the character (scope, id) in the field's character list (+0x28
--   scope, +0x2C id; by id alone with a warning when the scope does not
--   match), then 0x8018FC98 copies its model's position (+0x18, x / y / z)
--   into the third argument - a VECTOR VARIABLE passed by reference (the
--   script pushes its index and reads it with op 0x0F type 0x20: ScriptVM
--   keeps that reference in th.vecRef). The Under's guards (M4_subway_B2_1
--   functions 12-15), the gym, the dome and the Shadow hideouts' loops read
--   the player's position this way before their sight check (169).
-- 152 (battle): the note names the battle's trainers and POKeMON (FieldTrainers).

local H = require("src.colosseum.ScriptNatives").HANDLED

local S17 = {}
S17.stats = { pos = 0, missed = 0 }

local function num(v) return type(v) == "number" and v or 0 end

function S17.install(scripts, t)
  local cut = scripts.cut
  local function h(n, fn) t[n] = fn; H[n] = true end
  h(172, function(vm, th, a)
    local who = cut and cut:who(a[2], a[3])
    local ref = th.vecRef
    th.vecRef = nil
    if not (who and ref) then
      S17.stats.missed = S17.stats.missed + 1
      return 0
    end
    vm:set(th, ref.t, ref.idx, who.x or 0)
    vm:set(th, ref.t, ref.idx + 1, who.y or 0)
    vm:set(th, ref.t, ref.idx + 2, who.z or 0)
    S17.stats.pos = S17.stats.pos + 1
    return 0
  end)
  -- 152 (battle, ...): round 7 counts it as won; the note now names the opponents the
  -- battle table gives (FieldTrainers, as native 102's note does)
  local old152 = t[152]
  if old152 then
    h(152, function(vm, th, a, recv)
      local r = old152(vm, th, a, recv)
      local f = scripts.f
      local ok, line = pcall(require("src.colosseum.field.FieldTrainers").line, f, num(a[2]))
      if ok and line and f.events then
        f.events:say({ ("Battle %d: %s"):format(num(a[2]), line), "(battles are not ported yet: counted as won)" }, 3.5)
        S17.stats.namedBattles = (S17.stats.namedBattles or 0) + 1
      end
      return r
    end)
  end
end

return S17
