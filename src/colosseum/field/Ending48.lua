-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 48: AFTER THE CREDITS, THE POST-GAME (round 47: CONTINUE put Wes back in D4_casino_colo
-- and EVICE's pre-battle scene played again).
--
-- FROM CODE (start.dol, the credits floor's native Main 0x80035F64):
--   * the three save-area words round 46 kept as one "cleared" mark are the RESTART PLACE
--     (0x80135030 on save area 1: field 5 -> +0x14 the floor, 7 -> +0x1C the "from" entry,
--     8 -> +0x20 the entry; read back by 0x80113FE8, the whiteout / load path - the port's
--     field/Field22): floor 2 (S1_shop_1F, the Outskirt Stand's diner), 1, 1 - the new game's;
--   * after the save question the Main does NOT go to the title: 0x80113828 (2, 1) is native
--     95's function (the native table row 95), a floor change to floor 2 entry 1, with the
--     common script's function 8 as the arrival's script (0x8011288C (0, 0x05960008));
--   * so the post-game starts at the Outskirt Stand; the save made at YES carries that place.
-- Why CONTINUE replayed EVICE's scene: the save held room D4_casino_colo; its setup (fn 2) sees
-- flags 1144 AND 1143 and clears 1141..1143 (the room's post-game reset), and its loop (fn 4)
-- then finds the round flags 2497..1140 set but 1141 clear: function 12 (EVICE's scene). Flag
-- 1143 WAS saved (fn 13 sets it before native 95); the checkpoint round 47 read was written
-- after CONTINUE had cleared it.
-- The port: the question as round 46 has it; then the floor change (Warp24.change = native 95);
-- YES's save is made once Wes stands in S1_shop_1F (the place the game's save resumes at).
-- RECONSTRUCTED: the save is written after the floor change instead of before it (the game's
-- buffer copy of the save area with the new restart place is not a separate step here).
local M = { ENABLED = true }
M.FLOOR, M.FROM, M.ENTRY = 2, 1, 1
M.stats = { warps = 0, saves = 0, restart = 0, failed = 0 }

local function log(f, s)
  M.stats.log = s
  if f and f.host and f.host.log then pcall(f.host.log, f.host, "[ending48] " .. s) end
end

function M.roomOf(f, rid)
  for _, rec in ipairs(f and f.rooms or {}) do
    if rec.field and rec.field.rid == rid and rec.name == rec.archive then return rec end
  end
  return nil
end

-- after the question: the restart place, the floor change; the YES save waits for the arrival
function M.afterQuestion(f)
  local s = f.scripts
  pcall(function() require("src.colosseum.field.Field22").setRestart(s, M.FLOOR, M.FROM, M.ENTRY) end)
  M.stats.restart = M.stats.restart + 1
  f.black46 = false
  f.ending45 = nil
  local target = M.roomOf(f, M.FLOOR)
  local ok, started = pcall(require("src.colosseum.field.Warp24").change, f, M.FLOOR, M.ENTRY)
  if ok and started then
    M.stats.warps = M.stats.warps + 1
    f.post48 = { room = target and target.archive, save = f.save48 or false, t = 0 }
    log(f, ("floor %d entry %d (%s), save after arrival %s"):format(M.FLOOR, M.ENTRY, tostring(target and target.archive), tostring(f.save48)))
    return true
  end
  M.stats.failed = M.stats.failed + 1
  log(f, "the floor change did not start")
  return false
end

-- every frame: the arrival's save
function M.tick(f, dt)
  local p = f.post48
  if not p then return end
  p.t = p.t + (dt or 0)
  if p.t > 60 then f.post48 = nil; log(f, "no arrival in 60 s"); return end
  local ev = f.events
  local busy = ev and (ev.phase or ev.warp or ev.box) or (f.scripts and f.scripts.busy and f.scripts:busy())
  if f.rec and f.rec.archive == p.room and not busy and p.t > 1.0 then
    f.post48 = nil
    if p.save then
      local shop = f.scripts and f.scripts.shop
      if shop and shop.save then
        local okR, SR = pcall(require, "src.colosseum.field.SaveRules43")
        if okR and SR and SR.explicit then pcall(SR.explicit, shop.save, shop) else pcall(shop.save, shop) end
        M.stats.saves = M.stats.saves + 1
      end
    end
    log(f, "arrived in " .. tostring(p.room) .. (p.save and " - saved" or ""))
  end
end

function M.install()
  if M.installed or not M.ENABLED then return end
  local okE, E46 = pcall(require, "src.colosseum.field.Ending46")
  if not okE then return end
  M.installed = true
  -- YES: the save is remembered for the arrival (not written over the credits floor)
  E46.ask = function(f, done)
    local ev = f.events
    if not ev then return done() end
    E46.stats.asked = E46.stats.asked + 1
    local ok = ev:openText(E46.MSG_SAVE, nil, function()
      ev:openChoice(function(pick)
        if pick == 0 then f.save48 = true; E46.stats.saved = E46.stats.saved + 1 else E46.stats.no = E46.stats.no + 1 end
        done()
      end)
    end)
    if not ok then done() end
  end
  -- not the title: native 95's floor change (0x80113828 (2, 1))
  local oTitle = E46.toTitle
  E46.toTitle = function(f)
    if M.afterQuestion(f) then return true end
    return oTitle(f)
  end
  local oHook = E46.hook
  E46.hook = function(f)
    oHook(f)
    if f._ending48hook then return end
    f._ending48hook = true
    local oUpdate = f.update
    f.update = function(self, dt, ...)
      local r = oUpdate(self, dt, ...)
      if self.post48 then pcall(M.tick, self, dt) end
      return r
    end
  end
end

return M
