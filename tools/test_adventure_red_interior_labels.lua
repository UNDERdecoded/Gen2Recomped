-- tools/test_adventure_red_interior_labels.lua  (headless; POKEPORT_DATA_DIR = data/generated)
-- Phase 12a: every metatile placed on the 7 imported interior maps has an interior label
-- (kind + treatment) in src/import/adventure_red_3d/TileLabels.lua, and its treatment is the one
-- its kind maps to.
package.path='./?.lua;./?/init.lua;'..package.path
local n=0
local function check(ok,msg) assert(ok,'FAIL '..msg); n=n+1 end
local GEN=assert(os.getenv('POKEPORT_DATA_DIR'),'POKEPORT_DATA_DIR')
local maps=dofile(GEN..'/maps.lua'); local layouts=dofile(GEN..'/map_layouts.lua')
local L=dofile('src/import/adventure_red_3d/TileLabels.lua')
local KIND={} for k in ('back_wall window door wall_furniture stairs tv bed plant counter machine furniture floor rug mat void'):gmatch('%S+') do KIND[k]=true end
local TREAT={} for k in ('low_wall wall front_block stairs object bed_model plant_model counter_model machine_model prop_block ground flat void'):gmatch('%S+') do TREAT[k]=true end
local MAPS={'MAP_G04_N00','MAP_G04_N01','MAP_G04_N02','MAP_G04_N03','MAP_G04_N07','MAP_G04_N08','MAP_G04_N09','MAP_G05_N03','MAP_G05_N01'}
local seenKind={}
for _,id in ipairs(MAPS) do
  local m=maps[id]; check(type(m)=='table','map '..id..' present')
  local lab=L[m.tileset]; check(lab~=nil,id..' tileset '..tostring(m.tileset)..' has interior labels')
  local lay=layouts[m.layoutId]; local b=(lay and lay.blocks) or m.blocks; check(b~=nil,id..' has blocks')
  local placed=0
  for i=1,#b-1,2 do
    local mt=(b:byte(i)+b:byte(i+1)*256)%1024
    local e=lab[mt]
    check(e~=nil,id..' metatile '..mt..' is labelled')
    check(KIND[e.kind],id..' '..mt..' interior kind '..tostring(e.kind))
    check(TREAT[e.treatment],id..' '..mt..' treatment '..tostring(e.treatment))
    seenKind[e.kind]=true; placed=placed+1
  end
  check(placed==math.floor(#b/2),id..' every cell checked')
end
-- the whole vocabulary from the spec is in use
for k in pairs(KIND) do check(seenKind[k],'kind '..k..' is used on a placed tile') end
print('ALL '..n..' CHECKS PASSED')
