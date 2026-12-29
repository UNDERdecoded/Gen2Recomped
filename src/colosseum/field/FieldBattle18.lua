-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- BATTLES FROM THE FIELD'S SCRIPTS (round 18), installed by field/FieldScripts.
--
--   102 (battle id)  a trainer battle; 103 () its result
--   152 (battle id, ...) a story battle
-- Both now block the script thread and run the battle (battle/BattleApp) over
-- the field; the thread resumes when it ends. 103 returns the real result:
-- 2 won (the value the scripts test for, ScriptNatives.BATTLE_WON), 3 lost
-- (RECONSTRUCTED: any value but 2 takes the scripts' lost branch). 152
-- resumes with 0 when won (as round 7's stub did: the story goes on) and 1
-- when lost. Without the battle data (an old cache) the round 7 / 17 notes
-- stay. While a battle runs the field's update / draw / keys go to it.

local VM = require("src.colosseum.ScriptVM")
local H = require("src.colosseum.ScriptNatives").HANDLED

local M = {}
M.DISABLE = false
M.WON, M.LOST = 2, 3
M.stats = { started = 0, won = 0, lost = 0, failed = 0 }

local function num(v) return type(v) == "number" and v or 0 end

-- the field instance's methods go to the battle while one runs
function M.hookField(f)
  if f._battleHooked then return end
  f._battleHooked = true
  local F = getmetatable(f) and getmetatable(f).__index or {}
  for _, name in ipairs({ "update", "draw", "keypressed", "gamepadpressed", "touchpressed" }) do
    local orig = f[name] or F[name]
    f[name] = function(self, ...)
      local b = self.battle
      if b then
        if name == "update" then
          local ok, err = pcall(b.update, b, ...)
          if not ok then M.fail(self, err) end
          pcall(require("src.colosseum.ColosseumAudio").update)
          return
        elseif name == "draw" then
          love.graphics.clear(0, 0, 0, 1)
          local L = self:layout()
          local ok, err = pcall(b.draw, b, L)
          if not ok then M.fail(self, err) end
          pcall(self.drawTop, self, L)
          if self.showHud then
            local g = love.graphics
            g.setColor(0, 0, 0, 0.55); g.rectangle("fill", L.view.x, L.view.y, L.view.w, 22)
            g.setColor(1, 1, 1, 1); g.setFont(self:font(12 * L.u)); g.print(b:hudLine(), L.view.x + 6, L.view.y + 4)
          end
          return
        elseif name == "keypressed" then
          local k = ...
          if k == "h" then self.showHud = not self.showHud; return end
          if k == require("src.colosseum.field.Field").BAR_KEY then return require("src.colosseum.field.Field").toggleBar() end -- bar
          return b:keypressed(k)
        elseif name == "gamepadpressed" then
          local _, btn = ...
          return b:gamepadpressed(btn)
        elseif name == "touchpressed" then
          return b:touchpressed(...)
        end
      end
      if orig then return orig(self, ...) end
    end
  end
end

function M.fail(f, err)
  M.stats.failed = M.stats.failed + 1
  M.lastError = tostring(err)
  print("colosseum battle error: " .. tostring(err))
  local b = f.battle
  if b and not b.finished then
    b.finished = true
    if b.opts.onDone then b.opts.onDone("won", b) end
  end
end

-- start battle `id` for thread th of vm; kind = 102 | 152; returns the native's value
function M.start(scripts, vm, th, id, kind)
  local f = scripts.f
  if M.DISABLE or not f then return nil end
  local shop = scripts.shop
  local party = shop and shop.st and shop.st.party
  local BA = require("src.colosseum.battle.BattleApp")
  pcall(function() require("src.colosseum.battle.DemoBattleC5").install(BA) end) -- pt_c5: watched battles (no player side, e.g. 525 EAGUN v SKRUB)
  local okb, b, err = pcall(BA.new, f, id, {
    party = party,
    seed = M.seed,
    onDone = function(result, battle)
      f.battle = nil
      pcall(battle.release, battle)
      M.last = { id = id, result = result, turns = battle.stats.turns, log = battle.log }
      if result == "won" then M.stats.won = M.stats.won + 1 else M.stats.lost = M.stats.lost + 1 end
      if battle.demoC5 then -- pt_c5: a watched battle: the result for the script only (no win flag, no whiteout, no heal; Wes's party untouched)
        scripts.lastBattle = result
        if vm == scripts.vm then vm:resume(th, (kind ~= 152 or result == "won") and 0 or 1) end
        return
      end
      if result == "won" then pcall(require("src.colosseum.field.BattleWin77").onWon, f, id, scripts.flags) end -- story77: the battle's win flag (0x8020DAD0)
      scripts.lastBattle = result
      -- round 25: native 152 runs the same after-battle code (0x8020DAD0) as 102: its losses white out too (the row's byte +2)
      if (kind == 102 or kind == 152) and result ~= "won" and M.onLost and M.onLost(scripts, vm, th, id) then return end -- round 22: Field22
      if (kind == 102 or kind == 152) and result == "won" and M.onWon then M.onWon(scripts) end
      if kind == 152 then
        if vm == scripts.vm then vm:resume(th, result == "won" and 0 or 1) end
      else
        if vm == scripts.vm then vm:resume(th, 0) end
      end
      if result ~= "won" and shop and kind ~= 152 and not M.onLost then -- round 21: a 152 battle's script heals (native 216); round 22: Field22 (102 heals only on its whiteout)
        -- a loss: the party comes back healed at the field (RECONSTRUCTED: the game sends
        -- the player to the last POKeMON Center)
        for _, m in ipairs(shop.st.party or {}) do if m.max then m.hp = m.max; m.status = nil end end
      end
    end,
  })
  if not okb or not b then
    M.stats.failed = M.stats.failed + 1
    M.lastError = tostring(okb and err or b)
    return nil
  end
  M.hookField(f)
  f.battle = b
  M.stats.started = M.stats.started + 1
  return VM.block(th, "battle")
end

function M.install(scripts, t)
  local function h(n, fn) t[n] = fn; H[n] = true end
  local old102, old103, old152 = t[102], t[103], t[152]
  h(102, function(vm, th, a, recv)
    local r = M.start(scripts, vm, th, num(a[2]), 102)
    if r then return r end
    return old102 and old102(vm, th, a, recv) or 0
  end)
  h(103, function(vm, th, a, recv)
    local res = scripts.lastBattle
    if res == "won" then return M.WON elseif res == "lost" then return M.LOST end
    return old103 and old103(vm, th, a, recv) or M.WON
  end)
  h(152, function(vm, th, a, recv)
    local r = M.start(scripts, vm, th, num(a[2]), 152)
    if r then return r end
    return old152 and old152(vm, th, a, recv) or 0
  end)
end

pcall(function() require("src.colosseum.battle.fx.Trans7").install(M) end) -- fx r7: the battle transitions (field -> battle -> field) from start.dol

return M
