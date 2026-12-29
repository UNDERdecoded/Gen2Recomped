package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Content=require('src.import.AdventureRedContent')
local Rain=require('src.battle.AdventureRedRain')
local B=require('src.battle.BattleState')
local Weather=require('src.battle.Weather')
local function fixture()
 return setmetatable({data={audio={},adventureRedContent=Content.fromData({maps={},tilesets={}})},
  field={weather='RAIN',weatherPermanent=true},fieldWeatherFromMap='RAIN',
  queue={},nextInsert=0,phase='messages',fx={},game={save={options={}}}},B)
end
local b=fixture()
Weather.upkeep(b)
assert(b.queue[1].text=='Rain continues to fall.','native weather line must fit its original single row')
b.queue[2].fn()
local draws=0
local draw=love.graphics.draw
love.graphics.draw=function(...) draws=draws+1;return draw(...) end
for _=1,15 do b.nativeRain:update() end
Rain.draw(b)
love.graphics.draw=draw
assert(draws>0,'native rain artwork must load and draw through the real asset module')

-- A following battle action cannot execute while the native visual-task
-- barrier is active, but the ordinary drop tail may outlive that barrier.
local advanced=false
b.queue={{fn=function() advanced=true end}}
b.current=nil
b:updateQueue()
assert(not advanced,'battle queue must wait for native rain visual tasks')
for _=16,84 do b.nativeRain:update() end
b:updateQueue()
assert(not advanced,'reverse-fade task must finish before next battle action')
b.nativeRain:update()
b:updateQueue()
assert(advanced,'battle queue must resume when native fade tasks finish')
assert(#b.nativeRain.drops>0,'native drop tail must survive the script barrier')

-- Visual weather must not change subsequent combat RNG draws.
math.randomseed(137);local expected=math.random()
math.randomseed(137)
local randomBattle=fixture()
Rain.beginBattle(randomBattle)
for _=1,40 do randomBattle.nativeRain:update() end
assert(math.random()==expected,'rain particles must not consume combat randomness')
local G=require('src.battle.Gen3Battle')
local fieldWeather=require('src.world.Gen3Weather')
local oldFieldDraw=fieldWeather.draw
local veils=0
fieldWeather.draw=function() veils=veils+1 end
local dryInterval=fixture()
dryInterval.data.constants={}
G.drawWeather(dryInterval)
fieldWeather.draw=oldFieldDraw
assert(veils==0,'map rain must not draw a persistent procedural veil between native effects')
local changedWeather=fixture()
Weather.start(changedWeather,Weather.SUN)
Weather.start(changedWeather,Weather.RAIN)
assert(Weather.nativeVisualWeather(changedWeather)==nil,
 'Rain Dance after Sunny Day must not inherit the original map rain provenance')
local clearedWeather=fixture()
Weather.clear(clearedWeather)
Weather.start(clearedWeather,Weather.RAIN,true)
assert(Weather.nativeVisualWeather(clearedWeather)==nil,
 'ability rain after cleared map rain must not inherit map provenance')
print('PASS native rain art, battle barrier, drop tail and combat RNG isolation')
