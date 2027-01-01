-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- PRIZE MONEY (round 25). Until now a won trainer battle paid nothing and the
-- Pyrite Colosseum's prize (native 187) read 0. From start.dol (FORMATS.md
-- "Prize money"; the tables: Box25Import):
--   * the battle script's prize command (0x8021E754): PRIZE = factor x the
--     highest level among the foe's POKeMON x the foe trainer's CLASS PAY
--     (trainer +0x02 -> the class table's u16) x the player's multiplier
--     (battle field 0x48: 1, set to 2 by one hold effect - not ported);
--     factor = 4 when the battle KIND's flag 0x26 is set (the kind table's
--     +0x0A), else 1 for one trainer per side, 2 for more (the battle style's
--     +0x00).
--   * flag 0x26 set: the prize is ADDED TO FLAG 0xA9E (2718; native 183) -
--     the Colosseum's running total, which its receptionist pays out with
--     native 187 (read 2718) + native 133 (money += v) and resets with native
--     188 (2718 = v). Clear: the money is added at once and fight 30022 ("got
--     $ for winning") is shown with 0x13 = the player, 0x4B = the prize.
-- RECONSTRUCTED: the second level loop of 0x8021E754 (over the player's own
-- POKeMON, only those whose field 0xCF reads 1) is left out; the line comes
-- right after the battle's "won" line.

local M = {}
M.FLAG_TOTAL = 0xA9E
M.TEXT_GOT = 30022
M.CODE = { PLAYER = 0x13, MONEY = 0x4B }
M.MULT = 1
M.stats = { paid = 0, total = 0, banked = 0, lastPrize = 0, battles = 0, error = nil }

local function doc(f) return require("src.colosseum.field.Box25").load(f and f.cache) end

-- the prize of a won battle (nil when the tables are missing)
function M.prize(f, battleId, foeTrainer, foeLevels)
  local d = doc(f)
  if not d then return nil end
  local class = d.trainerClass and d.trainerClass[foeTrainer]
  local pay = class and d.pay and d.pay[class] or 0
  local maxLv = 0
  for _, lv in ipairs(foeLevels or {}) do if lv > maxLv then maxLv = lv end end
  local kind = d.battleKind and d.battleKind[battleId]
  local k = kind and d.kinds and d.kinds[kind]
  local SP = require("src.colosseum.plus.StoryPrize1") -- hoprize1: a Heart of Orre run pays its own style
  if k and k.f25 == 0 then return SP.prize(kind, maxLv, 0, M.MULT), false end -- exprule2: flag 0x25 (the kind row's +0x09) clear = 0x8021E754 leaves at once: no prize (Mt. Battle's 100 battles)
  local bank = k and (k.f26 or 0) ~= 0 or false
  local factor
  if bank then factor = 4
  else
    local per = 1
    local B23 = require("src.colosseum.battle.Battle23")
    local bd = B23.load(f.cache)
    local si = bd and bd.battles and bd.battles[battleId]
    local st = si and bd.styles and bd.styles[si]
    if st and st.trainers then per = st.trainers end
    factor = per <= 1 and 1 or 2
  end
  return SP.prize(kind, maxLv, factor * maxLv * pay * M.MULT, M.MULT), bank
end

local function flags(f) return f.scripts and f.scripts.flags or f.flags end

-- pay a won battle: the wallet + a line, or the Colosseum's total
function M.pay(app)
  local f = app.f
  if not f then return end
  M.stats.battles = M.stats.battles + 1
  local function line(n) -- goes before the battle's closing "finish"
    local q = app.queue
    local at = #q + 1
    for i = #q, 1, -1 do if q[i].t == "finish" then at = i; break end end
    table.insert(q, at, { t = "msg", id = M.TEXT_GOT, vars = { [M.CODE.PLAYER] = "WES", [M.CODE.MONEY] = tostring(n) } })
  end
  -- prizeline1 (user: "some trainers give me no money"): HEART OF ORRE's own trainers are paid by PlusBattle.finish, without a word
  local sp = app.plusSpec
  if sp and sp.kind == "trainer" then if (sp.prize or 0) > 0 then M.stats.lastPrize = sp.prize; line(sp.prize) end return end
  local levels = {}
  local side = app.b and app.b.sides and app.b.sides[2]
  for _, m in ipairs(side and side.party or {}) do levels[#levels + 1] = m.level or 0 end
  local prize, bank = M.prize(f, app.id, app.foeTrainer, levels)
  if not prize or prize <= 0 then return end
  M.stats.lastPrize = prize
  if bank then
    local fl = flags(f)
    if fl then fl:set(M.FLAG_TOTAL, fl:get(M.FLAG_TOTAL) + prize) end
    M.stats.banked = M.stats.banked + prize
    return
  end
  local shop = f.scripts and f.scripts.shop
  if shop and shop.st then shop.st.money = (shop.st.money or 0) + prize; pcall(shop.save, shop) end
  M.stats.paid = M.stats.paid + 1
  M.stats.total = M.stats.total + prize
  line(prize)
end

function M.install(BA)
  if BA._prize25 then return end
  BA._prize25 = true
  local orig = BA.next
  BA.next = function(self, ...)
    local r = orig(self, ...)
    local e = self.cur
    if e and e.t == "end" and e.result == "won" and not rawget(self, "_paid25") then
      rawset(self, "_paid25", true)
      local ok, err = pcall(M.pay, self)
      if not ok then M.stats.error = tostring(err); print("colosseum prize: " .. tostring(err)) end
    end
    return r
  end
end

-- natives 133 / 183 / 187 / 188 (start.dol 0x801CA940 / 0x801CA8B0 / 0x801CA91C / 0x801CA8F4)
function M.natives(scripts, t)
  local f = scripts and scripts.f
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function num(v) return type(v) == "number" and v or 0 end
  local function h(n, fn) t[n] = fn; H[n] = true end
  h(133, function(_, _, a)
    local shop = scripts.shop
    local v = num(a[2])
    if shop and shop.st then shop.st.money = math.max(0, (shop.st.money or 0) + v); pcall(shop.save, shop) end
    return shop and shop.st and shop.st.money or 0 -- story55: 0x801CA940 returns the money after the change (0x8012A5B0(0, 0xC))
  end)
  -- story55: native 134 (0x801CA990) = the money (0x8012A5B0(0, 0xC, 0)); the Pyrite hotel's heal (M2_hotel_1F fn 5)
  -- asks it before charging 100 - unhandled it read as 0 and the hotel always said there was not enough money
  h(134, function()
    local shop = scripts.shop
    return shop and shop.st and shop.st.money or 0
  end)
  h(183, function(_, _, a)
    local fl = flags(f)
    if not fl then return 0 end
    local v = fl:get(M.FLAG_TOTAL) + num(a[2])
    fl:set(M.FLAG_TOTAL, v)
    return v
  end)
  h(187, function()
    local fl = flags(f)
    return fl and fl:get(M.FLAG_TOTAL) or 0
  end)
  h(188, function(_, _, a)
    local fl = flags(f)
    if fl then fl:set(M.FLAG_TOTAL, num(a[2])) end
    return 0
  end)
end

return M
