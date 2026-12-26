-- Regression (2026-10-11): Adventure Red prologue TV reaction and dialogue
-- portraits.
-- Native evidence: a BizHawk capture (the "!" appears, then Red
-- hops in place on FireRed's sJumpY_High while the "!" stays up and rides
-- the hop) and the R3 PORTRAIT var log (VAR_0x8004 = portrait index,
-- VAR_0x8005 = side; Red 2/3/4, Green 7/8, side 1).
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
require('src.core.GameVersion').set('adventure_red')
local Gen3Commands=require('src.script.Gen3Commands')
local OverworldState=require('src.world.OverworldController')
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg);checks=checks+1;print('PASS '..msg) end

-- 1. jump_in_place keeps its facing turn and gains the 16-frame hop
local steps=Gen3Commands.movementSteps({{'jump_in_place_up',83}})
check(#steps==2 and steps[1].kind=='face' and steps[1].facing=='up' and steps[2].kind=='hop',
  'jump_in_place_up -> face up + hop')
local arc=Gen3Commands.JUMP_Y_HIGH
local seq={}
for i=0,15 do seq[#seq+1]=arc[i] end
check(table.concat(seq,',')=='-4,-6,-8,-10,-11,-12,-12,-12,-11,-10,-9,-8,-6,-4,0,0',
  'hop arc is sJumpY_High')

-- 2. the player pose follows the table and the arc clears when it lands
local Player=require('src.world.Player')
-- update() has already counted the frame off, so hopFrames 15 is entry 0
local p=setmetatable({px=96,py=96,facing='up',hopArc=arc,hopFrames=15,hopTotal=16},{__index=Player})
local ok,_,_,py,_,phase=pcall(p.pose,p)
check(ok and py==96+arc[0] and phase==1,'first hop frame is sJumpY_High[0] on the stepping frame ('..tostring(py)..')')
p.hopFrames=3
ok,_,_,py,_,phase=pcall(p.pose,p)
check(ok and py==96+arc[12] and phase==0,'late hop frame is entry 12, legs back to standing')
local anchorGround=select(2,OverworldState.emoteAnchor({px=96,py=96},{x=0,y=0}))
local anchorHop=select(2,OverworldState.emoteAnchor({px=96,py=96,hopArc=arc,hopFrames=13,hopTotal=16},{x=0,y=0}))
check(anchorHop-anchorGround==arc[2],'"!" icon rides the hop (SpriteCB_TrainerIcons copies y2)')

-- 3. the emote movement completes at once; the icon lives on for 60 frames
local done=0
local ow=setmetatable({scriptEmotes={},scriptMoves={}},{__index=OverworldState})
ow:scriptEmote({px=0,py=0},'exclamation',function() done=done+1 end)
check(done==0 and #ow.scriptEmotes==1 and #ow.scriptMoves==1 and ow.scriptMoves[1].pause==3,
  'emote action ends with a 2-frame step-end, icon stays on its own')
ow.scriptMoves[1].onDone(); ow.scriptMoves={}
for _=1,60 do ow:tickScriptEmotes() end
check(done==1 and #ow.scriptEmotes==0,'icon ends after 60 frames without re-running the chain')

-- 4. portraits come from the script's VAR_0x8004/0x8005, not the speaker name
local Commands=require('src.script.Commands')
local save={}
local ow2={}
local ctx={save=save,overworld=ow2}
Gen3Commands.setVar(save,0x8004,4); Gen3Commands.setVar(save,0x8005,1)
Commands.g3_adventure_portrait(ctx,true)
check(ow2.adventureRedPortrait and ow2.adventureRedPortrait.index==4 and ow2.adventureRedPortrait.side==1,
  'show (callnative 09413889) records Red expression 4 on the right')
Gen3Commands.setVar(save,0x8004,8)
Commands.g3_adventure_portrait(ctx,true)
check(ow2.adventureRedPortrait.index==8,'next show swaps to Green 8')
Commands.g3_adventure_portrait(ctx,false)
check(ow2.adventureRedPortrait==nil,'hide (callnative 09413911) clears it')
check(ow2.adventureRedBoxBlank==1,'hide blanks the message box for 1 frame')
Commands.g3_adventure_portrait(ctx,true)
check(ow2.adventureRedBoxBlank==2,'show blanks it for 2 frames')

-- 5. message box geometry and pace (native: frame x0-239, lines 15 apart,
--    MID text speed 4 frames a character)
local Theme=require('src.ui.Theme')
local Data=require('src.core.Data'); Data:load(); Theme.load(Data)
check(Theme.textBox.tx==1 and Theme.textBox.tw==28 and Theme.textBox.textX==16
  and Theme.textBox.linePitch==15,'Adventure Red box keeps the 28-tile template, text x16, pitch 15')

-- 6. landing dust and shadow placement
local dustDef=Data.constants and Data.constants.gen3GroundImpactDust
check(dustDef and dustDef.frames==3 and dustDef.frameTicks==8,'GroundImpactDust: 3 frames of 8')
print(('ALL %d CHECKS PASSED'):format(checks))
