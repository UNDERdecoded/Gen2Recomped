-- Adventure Red's conveniences: what each switch does, that a switch is still set after a restart, and that no other game sees them.
package.path = './?.lua;./?/init.lua;' .. package.path
local GameVersion = require('src.core.GameVersion')
local n = 0; local function ok(c, m) assert(c, 'FAIL ' .. m); n = n + 1; print('ok ' .. m) end
local real = GameVersion.get; local which = 'adventure_red'; GameVersion.get = function() return which end
local Q = require('src.world.ArQol')
local g = { save = { options = {} } }
ok(#Q.optionRows() == #Q.OPTIONS, 'one row a switch')
ok(Q.on(g, 'arMoveHints') and not Q.on(g, 'arAutoRun') and not Q.on(g, 'arInstantText'), 'hints start on, the other two off')
ok(Q.wantsRun(g, true) and not Q.wantsRun(g, false), 'B runs')
for _, r in ipairs(Q.optionRows()) do local was = r.value(g); r.step(g); ok(r.value(g) ~= was, r.label .. ' switches') end
ok(Q.wantsRun(g, false) and not Q.wantsRun(g, true), 'with AUTO RUN on, B walks')
-- saved and read back
local SaveData = require('src.core.SaveData')
local disk = {}
local fs = { write = function(p, s) disk[p] = s; return true end, read = function(p) return disk[p] end,
  getInfo = function(p) return disk[p] and { type = 'file', size = #disk[p] } or nil end, load = function(p) return (loadstring or load)(disk[p]) end,
  createDirectory = function() return true end, remove = function(p) disk[p] = nil; return true end }
SaveData.saveOptions(g.save.options, fs)
local back = SaveData.loadOptions(fs)
ok(back.arAutoRun == true and back.arInstantText == true and back.arMoveHints == false, 'the switches are still set after a restart')
which = 'firered'
ok(#Q.optionRows() == 0 and not Q.on(g, 'arAutoRun') and Q.wantsRun(g, true) and not Q.wantsRun(g, false), 'FireRed sees none of it')
GameVersion.get = real
-- the Start menu's clock names the chapter being played, and nothing once the story is over
do
  local Clock, J = require('src.ui.ArClock'), require('src.world.AdventureRedJournal')
  local keep, at = J.current, 1
  J.current = function() return at end
  ok(Clock.chapter({}) == 'Kanto 1/29', 'the clock names the Kanto chapter')
  at = 30; ok(Clock.chapter({}) == 'Kanto complete', 'the Orange Islands are not counted while they are being made')
  J.ORANGE_READY = true; ok(Clock.chapter({}) == 'Orange 1/25', 'and are once they are ready')
  at = #J.main() + 1; ok(Clock.chapter({}) == nil, 'and nothing after the last')
  J.current = keep
end
print(('PASS qol: %d checks'):format(n))
