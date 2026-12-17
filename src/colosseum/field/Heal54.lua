-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 54: EVERY HEAL RESTORES PP, AS THE GAME'S HEAL DOES (user decision 2026-12-16: used PP comes back
-- only through items or healing; Items51.PP_CARRY carries it between battles).
--
-- From start.dol:
--   * 0x8012086C heals ONE POKeMON: field 0x83 (HP) = field 0x87 (max HP), and for each of the four move
--     slots (field 0x7F = the move; 0x163 skipped as no move) field 0x80 (PP) = 0x8011BB6C(move, field 0x81
--     = its PP UPs) - the move's maximum PP; then the held-item states (0x7C / 0xC8).
--   * 0x801D0AFC heals the PARTY: per member (6) the HP from field 0x6E's check and 0x8012086C. Its callers:
--     native 83 (0x801D0BD0 -> 0x801D0DB0 / 0x801D0C30: the POKeMON Center / PC heal), native 216 (0x801C852C:
--     k = 0, unless flag 2222 - the scripts' heals: rest rooms, colosseum challenges, story scenes), the
--     whiteout after a lost 102 / 152 battle (0x8020DAD0), 0x8012AD50 and two front-end flows (0x80033278 /
--     0x80034FB4, not identified).
--     story57: 0x8012AD50 = poison while walking's whiteout (field/Poison57); 0x80034FB4 = scene 0x393's main (the
--     e-Reader card menu, carde_menu) and 0x80033278 its helper - not ported.
--   * 0x8012086C's other callers: BATTLE MODE's team copy (0x8006A990 / 0x8006AABC from 0x80069C0C: every
--     member healed before the battle), the PC BOX's store functions (0x80134E10: a POKeMON copied into box b
--     slot i; 0x80134BC0: into the first free slot - a deposit, a snag sent to the PC), 0x8025CDB8.
--
-- The port: FieldShop.heal (native 83) already restored PP (Items51); Field21.heal (native 216 and the
-- whiteout) and the PC's box did not, and Battle Mode copied the story party's used PP. Here:
--   * Field21.heal also restores PP (0x801D0AFC);
--   * a POKeMON put into a PC box (deposit, MOVE / SHIFT into a box, a snag past six) is healed (0x80134E10 /
--     0x80134BC0): HP, status, PP;
--   * Battle Mode's team copy restores PP (front/BattleMode5, one "-- story54" line: M.mon).
-- No game data here.

local M = { ENABLED = true }
M.stats = { party = 0, boxed = 0, members = 0 }

-- 0x8012086C: one POKeMON back to full (HP, status, every move's PP incl. its PP UPs)
function M.mon(m)
  if type(m) ~= "table" then return end
  if m.max then m.hp = m.max end
  m.status = nil
  m.pp, m.ppFor = nil, nil -- Items51.ppOf: no record = the move's maximum (base + PP UPs)
  M.stats.members = M.stats.members + 1
end

function M.installField21()
  local ok, F21 = pcall(require, "src.colosseum.field.Field21")
  if not (ok and type(F21) == "table" and F21.heal) or F21._heal54 then return end
  F21._heal54 = true
  local o = F21.heal
  F21.heal = function(scripts, ...)
    if M.ENABLED then
      local shop = scripts and scripts.shop
      local used = {}
      for _, m in ipairs(shop and shop.st and shop.st.party or {}) do
        if m.max then
          if m.pp then local t = {} for k, v in pairs(m.pp) do t[#t + 1] = k .. ":" .. tostring(v) end; used[#used + 1] = tostring(m.name) .. "[" .. table.concat(t, " ") .. "]" end
          m.pp, m.ppFor = nil, nil
        end
      end
      M.stats.party = M.stats.party + 1
      M.stats.ppCleared = (M.stats.ppCleared or 0) + #used
      M.lastUsed = table.concat(used, " ") -- (harness logs: the PP records this heal gave back)
      M.log = M.log or {}
      if #M.log < 64 then M.log[#M.log + 1] = M.lastUsed end
    end
    return o(scripts, ...) -- HP / status, then its save (the PP already reset)
  end
end

local function healBoxes(P, st)
  local n = 0
  for _, box in ipairs(P.boxes(st) or {}) do
    for i = 1, P.SLOTS or 30 do
      local m = box[i]
      if m and ((m.max and m.hp ~= m.max) or m.status or m.pp) then M.mon(m); n = n + 1 end
    end
  end
  M.stats.boxed = M.stats.boxed + n
  return n
end
M.healBoxes = healBoxes

function M.installPc()
  local ok, P = pcall(require, "src.colosseum.field.Pc33")
  if not (ok and type(P) == "table") or P._heal54 then return end
  P._heal54 = true
  for _, name in ipairs({ "deposit", "place", "migrate" }) do
    local o = P[name]
    if o then
      P[name] = function(st, ...)
        local r = { o(st, ...) }
        if M.ENABLED and r[1] then pcall(healBoxes, P, st) end -- everything that went into a box was stored by 0x80134E10 / 0x80134BC0
        return unpack(r)
      end
    end
  end
end

function M.install()
  pcall(M.installField21)
  pcall(M.installPc)
end

return M
