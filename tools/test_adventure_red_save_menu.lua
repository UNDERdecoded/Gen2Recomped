-- tools/test_adventure_red_save_menu.lua
-- A saved Adventure Red game is reachable: slot files on disk that lost
-- their options.lua registry entry are adopted again, the title opens the
-- main menu, and the menu offers CONTINUE (plus OPTION / EXIT GAME, which
-- FireRed's own menu still leaves out).
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg); checks=checks+1; print('PASS '..msg) end
local GV=require('src.core.GameVersion')
local SD=require('src.core.SaveData')
local Ser=require('src.core.SaveSerializer')
local fs=love.filesystem
-- the user's state: FireRed registered, Adventure Red's slot1 on disk only
SD.saveOptions({ saveSlots = { firered = { active = 'slot1', list = { 'slot1' } } } })
fs.write('saves/adventure_red/slot1.lua', Ser.encode({ version = 'adventure_red',
  player = { map = 'MAP_G04_N05', x = 12, y = 5, name = 'A' },
  adventureRed = { storyPhase = 'chapter1_phantom_pokemon' } }))
SD.resetSlotState()
GV.set('adventure_red')
check(SD.saveFilename('adventure_red') == 'saves/adventure_red/slot1.lua',
  'an unregistered slot on disk is adopted as the active slot')
local reg = SD.loadOptions().saveSlots
check(reg.adventure_red and reg.adventure_red.active == 'slot1', 'the adoption is written back to options.lua')
check(reg.firered and reg.firered.active == 'slot1', 'other games\' registries are untouched')
local loaded = SD.load()
check(loaded and loaded.player.map == 'MAP_G04_N05', 'CONTINUE loads the saved position')
-- a version with no slot files at all still resolves to nothing
SD.resetSlotState()
check(SD.saveFilename('emerald') == 'save' .. GV.info('emerald').saveSuffix .. '.lua', 'no slot files -> legacy name, nothing invented')

-- the title opens the main menu
local pushed
package.loaded['src.ui.Screens'] = { push = function(_, id, opts) pushed = { id = id, opts = opts } end }
local Title = require('src.ui.AdventureRedTitle')
local game = { input = { wasPressed = function(_, b) return b == 'a' end }, data = {} }
local t = Title.new(game, { onNewGame = function() end, onContinue = function() end })
t:update()
check(pushed and pushed.id == 'Gen3MainMenu' and pushed.opts.onContinue, 'A on the title opens the main menu with CONTINUE wired')
package.loaded['src.ui.Screens'] = nil

-- menu rows
package.loaded['src.ui.Gen3MainMenu'] = nil
local Menu = require('src.ui.Gen3MainMenu')
local function keys(m) local k = {} for _, it in ipairs(m.items) do k[#k + 1] = it.key end return table.concat(k, ',') end
local m = Menu.new({ data = {} }, {})
check(keys(m) == 'continue,newGame,option,exit', 'Adventure Red with a save: CONTINUE, NEW GAME, OPTION, EXIT GAME (' .. keys(m) .. ')')
GV.set('firered'); SD.resetSlotState()
fs.write('saves/firered/slot1.lua', Ser.encode({ version = 'firered', player = { map = 'X' } }))
local fr = Menu.new({ data = {} }, {})
check(keys(fr) == 'continue,newGame', 'FireRed\'s menu is unchanged (' .. keys(fr) .. ')')
print(('ALL %d CHECKS PASSED'):format(checks))
