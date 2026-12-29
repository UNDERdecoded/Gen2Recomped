-- tools/test_adventure_red_volume_geometry.lua
-- The Lua jacket geometry reproduces tools/blender/adventure_red_volume/
-- volume_geometry.py for the committed params.json, and the mesh parts are
-- well-formed (closed seam, under the triangle budget).
package.path='./?.lua;./?/init.lua;'..package.path
local Geo=require('src.ui.AdventureRedVolumeGeometry')
local checks=0
local function check(ok,msg) assert(ok,'FAIL '..msg); checks=checks+1; print('PASS '..msg) end
local L=Geo.jacketLayout(Geo.PARAMS,480)
check(L.width==1123 and L.height==721,'jacket size matches volume_geometry.py')
check(L.back[1]==0 and L.back[2]==480,'back panel')
check(L.wrap[1]==480 and L.wrap[2]==643,'spine wrap')
check(L.spineFace[1]==532 and L.spineFace[2]==591,'spine face')
check(L.front[1]==643 and L.front[2]==1123,'front panel')
local g=Geo.section(Geo.PARAMS)
check(#g.pts==2+16+1+16+1,'cross-section point count (wrap_steps 16)')
check(g.crease==#g.pts-1,'crease is the last arc point')
local parts=Geo.buildParts(Geo.PARAMS)
for _,k in ipairs({'backArt','frontArt','backSolid','frontSolid','pages','firstPage'}) do
  check(#parts[k]>0 and #parts[k]%3==0,k..' is a triangle list')
end
-- closed seam: some back-art vertex sits exactly on the crease, where the
-- first front-art vertex (hinge-relative) starts
local hx,hy=parts.hinge[1],parts.hinge[2]
local f0=parts.frontArt[1]
local found=false
for _,v in ipairs(parts.backArt) do
  if math.abs(v[1]-(f0[1]+hx))<1e-9 and math.abs(v[2]-(f0[2]+hy))<1e-9 then found=true break end
end
check(found,'front art starts exactly where back art ends (no seam when closed)')
local tri=0 for _,k in ipairs({'backArt','frontArt','backSolid','frontSolid','pages','firstPage'}) do tri=tri+#parts[k]/3 end
check(tri<4000,'under the ~3k triangle budget ('..tri..')')
print(('ALL %d CHECKS PASSED'):format(checks))
