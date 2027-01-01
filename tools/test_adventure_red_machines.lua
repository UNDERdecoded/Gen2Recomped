-- Adventure Red: 120 TMs and 8 HMs, each teaching its move; learn sets of 16 bytes a species.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub'); require('src.core.GameVersion').set('adventure_red')
local Data=require('src.core.Data'); Data:load(); local n=0
for id,def in pairs(Data.items) do if type(def)=='table' and def.pocket=='TM_HM' then n=n+1; assert(def.machine and Data.moves[def.machine.move],id..' teaches nothing') end end
assert(n==128,'128 machines, not '..n)
local function teaches(id,move) assert(Data.items[id].machine.move==move,id..' teaches '..tostring(Data.items[id].machine.move)) end
teaches('TM06','TOXIC'); teaches('TM22','SOLARBEAM'); teaches('TM39','ROCK_TOMB'); teaches('TM44','REST'); teaches('TM73','THUNDER_WAVE'); teaches('HM01','CUT'); teaches('HM07','WATERFALL'); teaches('HM08','DIVE'); teaches('HM02','WHIRLPOOL'); teaches('HM03','SURF'); teaches('HM04','STRENGTH')
local function can(sp,move) for _,m in ipairs(Data.pokemon[sp].tmhm) do if m==move then return true end end return false end
assert(can('VENUSAUR','SOLARBEAM') and can('VENUSAUR','CUT') and not can('VENUSAUR','SURF'),'Venusaur'); assert(can('POLIWRATH','SURF') and not can('POLIWRATH','CUT'),'Poliwrath')
assert(can('PIDGEOT','AERIAL_ACE') and can('PIKACHU','THUNDERBOLT') and can('ONIX','ROCK_TOMB') and #Data.pokemon.CATERPIE.tmhm<5,'others')
assert(next(require('src.ui.MoveLearnMenu').hmMoves({data=Data}))==nil,'any move can be forgotten')
print('PASS adventure red machines')
