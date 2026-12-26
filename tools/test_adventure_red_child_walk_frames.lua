-- Regression (2026-10-14): ten-years-ago Red's walk cards in voxel mode.
-- The child sheet (expanded row 127) publishes its own facing table in
-- Data.lua. The voxel pass used the generic Game Boy tables instead, so a
-- walking child flicked between front, back and side pictures. This suite
-- pins the frames the shared SpriteRenderer.facingFrames answers, which the
-- voxel pass (VoxelScene frameFor) now reads first.
package.path='./?.lua;./?/init.lua;'..package.path
love=require('tests.love_stub')
local SR=require('src.render.SpriteRenderer')
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg);checks=checks+1;print('PASS '..msg) end

-- the def Data.lua builds for SPRITE_ADVENTURE_RED_CHILD
local child={frames=9,walker=true,frameWidth=16,frameHeight=32,
  facings={down={0,3,4},up={1,5,6},left={2,7,8},right={2,7,8}},
  facingsMirrorRight=true}

check(SR.facingFrames(child,'down',0)==0 and SR.facingFrames(child,'up',0)==1
  and SR.facingFrames(child,'left',0)==2 and SR.facingFrames(child,'right',0)==2,
  'standing: down 0, up 1, side 2')
check(SR.facingFrames(child,'down',1,false)==3 and SR.facingFrames(child,'down',1,true)==4,
  'walking down alternates walk-down 1/2 (frames 3/4)')
check(SR.facingFrames(child,'up',1,false)==5 and SR.facingFrames(child,'up',1,true)==6,
  'walking up alternates walk-up 1/2 (frames 5/6)')
check(SR.facingFrames(child,'left',1,false)==7 and SR.facingFrames(child,'left',1,true)==8,
  'walking left alternates walk-side 1/2 (frames 7/8)')
check(SR.facingFrames(child,'right',1,false)==7 and SR.facingFrames(child,'right',1,true)==8,
  'walking right uses the same side frames as left')

-- the bug: walking up must never show a front picture (0, 3 or 4)
local front={[0]=true,[3]=true,[4]=true}
for _,stepFlip in ipairs({false,true}) do
  local f=SR.facingFrames(child,'up',1,stepFlip)
  check(not front[f],'walking up (step '..tostring(stepFlip)..') shows a back picture, not front '..tostring(f))
end

-- an ordinary sheet without its own facings still answers nil (generic path)
check(SR.facingFrames({frames=9,walker=true},'down',1,false)==nil,
  'a sheet without facings keeps the generic tables')

print(('ALL %d CHECKS PASSED (child walk frames)'):format(checks))
