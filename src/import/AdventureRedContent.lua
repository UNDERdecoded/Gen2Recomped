-- Versioned presentation identities. Story phases, actors, costumes and
-- map instances are separate namespaces; graphics banks never imply an era.
local Content={SCHEMA='adventure-red-content',VERSION=1,
  ROM_SHA1='b787edeb95f8b606ff33caaab3b257f24db6825c'}
Content.NAMESPACES={'story_phases','maps','actors','outfits','tilesets','metatiles',
  'species','trainers','ui','audio','battle_effects','story_checkpoints'}

-- Lighting is not a per-map constant on this cartridge: the patch's RTC hook
-- tints outdoor map types by the hour (src/world/AdventureRedDayNight.lua).
-- The manifest declares that policy beside the map identities so render mods
-- can follow it; indoor/underground types are left untinted by the ROM.
local UNTINTED_MAP_TYPES={NONE=true,UNDERGROUND=true,INDOOR=true,SECRET_BASE=true}
local LIGHTING_POLICY='cartridge_rtc_hour'

local function copy(value)
  if type(value)~='table' then return value end
  local out={};for k,v in pairs(value) do out[k]=copy(v) end;return out
end
local function integer(value) return type(value)=='number' and value>0 and value%1==0 end
local function failure(path,why) return nil,'Adventure Red content '..path..': '..why end

function Content.validate(manifest)
  if type(manifest)~='table' then return failure('manifest','expected a table') end
  if manifest.schema~=Content.SCHEMA then return failure('schema','unsupported schema') end
  if manifest.schema_version~=Content.VERSION then return failure('schema_version','unsupported contract version') end
  local game=manifest.game
  if type(game)~='table' or game.id~='adventure_red' or game.generation~=3 then
    return failure('game','expected Adventure Red generation 3')
  end
  if game.rom_sha1~=Content.ROM_SHA1 then return failure('game.rom_sha1','wrong cartridge fingerprint') end
  if type(manifest.namespaces)~='table' then return failure('namespaces','missing identity namespaces') end
  local dialoguePalette=manifest.dialogue_palette
  if dialoguePalette~=nil then
    if type(dialoguePalette)~='table' or type(dialoguePalette.colors)~='table' then
      return failure('dialogue_palette','invalid cartridge text palette')
    end
    if type(dialoguePalette.source)~='table'
        or dialoguePalette.source.rom_sha1~=Content.ROM_SHA1
        or type(dialoguePalette.source.evidence)~='string'
        or dialoguePalette.source.evidence=='' then
      return failure('dialogue_palette.source','missing cartridge provenance')
    end
    for index=0,15 do
      local color=dialoguePalette.colors[index]
      if type(color)~='table' or type(color[1])~='number'
          or type(color[2])~='number' or type(color[3])~='number' then
        return failure('dialogue_palette.colors.'..index,'invalid RGB entry')
      end
    end
  end
  local allowed={}
  for _,name in ipairs(Content.NAMESPACES) do
    allowed[name]=true
    local records=manifest.namespaces[name]
    if type(records)~='table' then return failure('namespaces.'..name,'missing namespace') end
    for id,record in pairs(records) do
      local path=name..'.'..tostring(id)
      if type(id)~='string' or id=='' or type(record)~='table' then return failure(path,'invalid identity record') end
      if record.id~=id or record.namespace~=name then return failure(path,'identity or namespace collision') end
      local source=record.source
      if type(source)~='table' or type(source.evidence)~='string' or source.evidence==''
          or not ({verified=true,provisional=true,unresolved=true})[source.confidence] then
        return failure(path..'.source','provenance and confidence are required')
      end
      if name=='actors' then
        if type(record.runtime_sprite_id)~='string' or type(record.image)~='string' then return failure(path,'missing sprite binding') end
        if not integer(record.frame_width) or record.frame_width%8~=0
            or not integer(record.frame_height) or record.frame_height%8~=0
            or not integer(record.frames) then return failure(path,'invalid frame dimensions or count') end
        if type(record.anchor)~='table' or type(record.anchor.x)~='number'
            or type(record.anchor.y)~='number' or record.anchor.x<0
            or record.anchor.x>record.frame_width or record.anchor.y<0
            or record.anchor.y>record.frame_height then return failure(path..'.anchor','invalid sprite anchor') end
        if record.frame_order and #record.frame_order~=record.frames then return failure(path..'.frame_order','frame count mismatch') end
      elseif name=='ui' and tostring(id):match('^menus%.') then
        if type(record.runtime_record)~='string' or record.runtime_record=='' then
          return failure(path,'missing runtime UI record')
        end
        if type(record.assets)~='table' then
          return failure(path,'missing cartridge UI asset list')
        end
        for _,asset in ipairs(record.assets) do
          if type(asset)~='string' or asset=='' then
            return failure(path..'.assets','invalid cartridge UI asset path')
          end
        end
      elseif name=='maps' then
        if type(record.runtime_id)~='string' or not integer(record.width) or not integer(record.height)
            or record.cell_pixels~=16 then return failure(path,'invalid native map geometry') end
        if record.tileset~=nil and (type(record.tileset)~='string' or record.tileset=='') then
          return failure(path..'.tileset','invalid native tileset identity')
        end
        if record.lighting~=nil and record.lighting~='day'
            and record.lighting~='evening' and record.lighting~='night' then
          return failure(path..'.lighting','unsupported lighting mode')
        end
        if record.lighting_policy~=nil and record.lighting_policy~=LIGHTING_POLICY then
          return failure(path..'.lighting_policy','unsupported lighting policy')
        end
        for _,field in ipairs({'collision','elevation'}) do
          if type(record[field])~='table' or #record[field]~=record.width*record.height then return failure(path..'.'..field,'cell count mismatch') end
        end
      end
    end
  end
  for name in pairs(manifest.namespaces) do if not allowed[name] then return failure('namespaces.'..tostring(name),'unsupported namespace') end end
  local actors=manifest.namespaces.actors
  for id,sprite in pairs({['red.default_outfit']='SPRITE_ADVENTURE_RED',['red.ten_years_ago']='SPRITE_ADVENTURE_RED_CHILD'}) do
    if not actors[id] or actors[id].runtime_sprite_id~=sprite then return failure('actors.'..id,'required Red identity is missing or substituted') end
  end
  return copy(manifest)
end

function Content.resolve(manifest,namespace,id)
  local records=type(manifest)=='table' and manifest.namespaces and manifest.namespaces[namespace]
  local record=records and records[id]
  if not record then return failure(tostring(namespace)..'.'..tostring(id),'missing identity') end
  return copy(record)
end

-- Build the live, versioned view from imported records. This is deliberately
-- additive: unresolved namespaces stay present and empty so a mod cannot
-- mistake a partial cache for a universal identity table.
function Content.fromData(data)
  local GameVersion=require('src.core.GameVersion')
  if not (data and GameVersion.get()=='adventure_red') then return nil end
  local manifest={schema=Content.SCHEMA,schema_version=Content.VERSION,
    game={id='adventure_red',generation=3,rom_sha1=Content.ROM_SHA1},
    scope={complete=false},namespaces={},verified_external_mods={},
    -- Dialogue ink is a separate presentation table.  A missing speaker
    -- deliberately falls through to the native black glyph palette; this
    -- prevents a guessed colour from leaking into a later scene while still
    -- giving mods a stable place to add cartridge-verified speaker styles.
    dialogue_palettes={},
    -- sTextWindowPalettes bank 0 from the patched Adventure Red cartridge.
    -- The printer's dynamic colour command selects these entries by index;
    -- keeping the complete bank here makes every speaker colour available to
    -- the runtime and to mods without guessing from a character name.
    dialogue_palette={
      default_text=2, default_shadow=3,
      colors={
        [0]={115/255,206/255,165/255,1},
        [1]={1,1,1,1},
        [2]={99/255,99/255,99/255,1},
        [3]={197/255,197/255,197/255,1},
        [4]={230/255,8/255,8/255,1},
        [5]={214/255,173/255,33/255,1},
        [6]={33/255,156/255,8/255,1},
        [7]={148/255,247/255,148/255,1},
        [8]={49/255,82/255,206/255,1},
        [9]={165/255,197/255,247/255,1},
        [10]={1,1,1,1},
        [11]={1,1,1,1},
        [12]={222/255,214/255,206/255,1},
        [13]={230/255,90/255,66/255,1},
        [14]={165/255,66/255,41/255,1},
        [15]={41/255,49/255,41/255,1},
      },
      source={kind='cartridge',confidence='verified',rom_sha1=Content.ROM_SHA1,
        evidence='patched Adventure Red sTextWindowPalettes bank 0 at ROM 0x471DEC; indices 2/3/4/6/8 verified against original dialogue captures'},
    }}
  for _,name in ipairs(Content.NAMESPACES) do manifest.namespaces[name]={} end
  local source={kind='cartridge',confidence='verified',evidence='imported Adventure Red cache with ROM provenance'}
  local function record(ns,id,value)
    if value then value.id=id;value.namespace=ns;value.source=value.source or source;manifest.namespaces[ns][id]=value end
  end
  record('actors','red.default_outfit',{runtime_sprite_id='SPRITE_ADVENTURE_RED',image='assets/generated/adventure_red/red_player.png',frame_width=16,frame_height=32,frames=9,anchor={x=8,y=32}})
  record('actors','red.ten_years_ago',{runtime_sprite_id='SPRITE_ADVENTURE_RED_CHILD',image='assets/generated/adventure_red/red_child.png',frame_width=16,frame_height=32,frames=9,anchor={x=8,y=32},graphics_bank=1,graphics_row=127})
  record('battle_effects','weather.rain',{
    image='assets/generated/adventure_red/battle_rain.png',
    frame_width=16,frame_height=32,frames=7,
    animation_holds={2,2,2,6,2,2,2},
    sound_effect=120,sound_pan=-64,
    palette_zero_transparent=true,
    source={kind='cartridge',confidence='verified',rom_sha1=Content.ROM_SHA1,
      evidence='patched ROM rain art 0xD115CC (1792 bytes), palette 0xD02894 (32 bytes); GeneralAnimation table 0x1C6E80 entry 20'},
  })
  -- Story portraits are presentation identities as well: keeping their paths
  -- in the same live manifest lets a renderer mod replace the artwork without
  -- changing TextBox.lua or confusing it with a field walk sprite.
  record('ui','red.story_portrait',{
    image='assets/generated/adventure_red/portraits/portrait_000.png',
    side='right',
    anchor={x=160,y=32},
    speaker_names={'{PLAYER}','A','Red'},
    default_expression='neutral',
    dialogue_palette='red',
    variants={
      neutral={image='assets/generated/adventure_red/portraits/portrait_000.png'},
      laugh={image='assets/generated/adventure_red/portraits/portrait_001.png'},
      smile={image='assets/generated/adventure_red/portraits/portrait_001.png'},
    },
    -- These are cartridge-observed text beats, not guesses based on the
    -- speaker's name. Mods can replace this table or provide
    -- expression_by_page for scenes whose pages are authored explicitly.
    expression_rules={
      {contains={'Hahahaha','Hahaha'},expression='laugh'},
      {contains={'Come on, buddy','Let’s help her','defeat anyone'},expression='smile'},
    },
    expression_source={
      kind='cartridge_capture', confidence='verified',
      rom_sha1=Content.ROM_SHA1,
      crop={x=176,y=38,width=64,height=74},
      frames={neutral=511,laugh=751,smile=871},
      evidence='the garden dialogue on the patched Adventure Red GBA capture',
    },
  })
  manifest.dialogue_palettes.red={
    speakers={'{PLAYER}','A','Red','RED'},
    maps={'MAP_G04_N05'},
    text_index=4, shadow_index=3,
    text={230/255,8/255,8/255,1},
    -- The cartridge's red speaker palette changes the ink only.  Its
    -- one-pixel glyph shadow stays the neutral 197/197/197 dialogue shadow;
    -- tinting that layer red makes every glyph look filled-in and bold.
    shadow={197/255,197/255,197/255,1},
    source={kind='cartridge_capture',confidence='verified',rom_sha1=Content.ROM_SHA1,
      evidence='garden dialogue captures: Adventure Red player lines use the red foreground palette'},
  }
  manifest.dialogue_palettes.green={
    speakers={'Green','???'},
    text_index=6, shadow_index=3,
    text={33/255,156/255,8/255,1},
    shadow={197/255,197/255,197/255,1},
    source={kind='cartridge_capture',confidence='verified',rom_sha1=Content.ROM_SHA1,
      evidence='patched Adventure Red FC 01 06 commands and original child-lab captures'},
  }
  manifest.dialogue_palettes.blue={
    speakers={'Blue'},
    text_index=8, shadow_index=3,
    text={49/255,82/255,206/255,1},
    shadow={197/255,197/255,197/255,1},
    source={kind='cartridge_palette',confidence='verified',rom_sha1=Content.ROM_SHA1,
      evidence='patched Adventure Red sTextWindowPalettes bank 0 index 8'},
  }
  -- The trainer card has a dedicated 64x64 front picture in the cartridge;
  -- it is not an overworld walking frame and not the story portrait.  Keeping
  -- this identity separate lets visual mods replace the card art alone.
  record('ui','red.trainer_card',{image='assets/generated/adventure_red/red_trainer_card.png',side='right',anchor={x=165,y=44},frame_width=64,frame_height=64,source={kind='cartridge',confidence='verified',evidence='ROM:gTrainerFrontPicTable[135] at 0x1100000; palette table 0x1200000; patched Adventure Red SHA-1 B787EDEB95F8B606FF33CAAAB3B257F24DB6825C'}})
  -- UI is a first-class mod boundary.  Each record names the runtime data
  -- table that owns the native geometry and carries only the generated asset
  -- paths found inside that table.  This prevents a menu mod from silently
  -- replacing a different screen, and prevents an absent Adventure Red
  -- screen from falling through to another cartridge's cache.
  local function assetPaths(value, out, seen)
    out, seen = out or {}, seen or {}
    if type(value) == 'string' then
      if value:match('^assets/generated/') then
        out[#out + 1] = value
      end
    elseif type(value) == 'table' and not seen[value] then
      seen[value] = true
      for _, child in pairs(value) do assetPaths(child, out, seen) end
    end
    return out
  end
  local function screen(id, runtimeRecord, evidence)
    local constants = data.constants or {}
    local runtime = constants[runtimeRecord]
    if type(runtime) ~= 'table' then return end
    record('ui', id, {
      runtime_record = runtimeRecord,
      layout = runtime.layout,
      assets = assetPaths(runtime),
      source = {kind='cartridge', confidence='verified', evidence=evidence},
    })
  end
  screen('menus.bag', 'gen3BagScreen',
    'Adventure Red cartridge import: gBagBg_Gfx and native bag window templates')
  screen('menus.pokemon_party', 'gen3PartyMenu',
    'Adventure Red cartridge import: party background, windows and slot art')
  screen('menus.pokemon_summary', 'gen3FRLGSummary',
    'Adventure Red cartridge import: pokemon_summary_screen assets and layout')
  screen('menus.trainer_card', 'gen3FRLGTrainerCard',
    'Adventure Red cartridge import: Kanto trainer-card art and tilemaps')
  screen('menus.battle_hud', 'gen3BattleHud',
    'Adventure Red cartridge import: healthbox sheets, bars and status art')
  local battleHud=manifest.namespaces.ui['menus.battle_hud']
  if battleHud then
    battleHud.layout={player={x=126,y=72},opponent={x=12,y=14}}
    battleHud.source={kind='cartridge_memory',confidence='verified',rom_sha1=Content.ROM_SHA1,
      evidence='sprite memory of the battle menu: player sprites 7/8 at (126,72)/(190,72); opponent sprites 9/10 at (12,14)/(76,14)'}
  end
  screen('menus.battle_textbox', 'gen3BattleTextbox',
    'Adventure Red cartridge import: battle textbox tiles, frames and cursor')
  record('ui','battle.trainer_intro',{
    template='{TRAINER}\nwould like to battle!',
    source={kind='cartridge',confidence='verified',rom_sha1=Content.ROM_SHA1,
      evidence='ROM 0x3FD366: FD 1C class, space, FD 1D trainer, FE would like to battle!, FB FF; native first Grunt capture'},
  })
  record('ui','battle.trainer_positions',{
    player={x=80,y=80},opponent={x=176,y=40},
    source={kind='cartridge_memory',confidence='verified',rom_sha1=Content.ROM_SHA1,
      evidence='sprite memory of the first Grunt battle: native 64x64 trainer back OAM (48,48), Grunt front OAM (144,8)'},
  })
  local battleTextbox=manifest.namespaces.ui['menus.battle_textbox']
  if battleTextbox then
    battleTextbox.layout=battleTextbox.layout or {}
    battleTextbox.layout.command_text_offset_y=2
    battleTextbox.layout.message_text_offset_y=2
    battleTextbox.source.evidence=battleTextbox.source.evidence
      .. '; battle menu capture: all 145 Fight glyph pixels match the extracted normal face at (136,122)'
  end
  screen('menus.start', 'gen3StartMenu',
    'Adventure Red cartridge import: start-menu labels, help bar and geometry')
  screen('menus.options', 'gen3Options',
    'Adventure Red cartridge import: native option labels, values and geometry')
  screen('menus.naming', 'gen3FRLGNaming',
    'Adventure Red cartridge import: naming-screen art and keyboard geometry')
  screen('menus.pokedex', 'gen3FRLGPokedex',
    'Adventure Red cartridge import: Pokédex art, tabs and cursor')
  screen('menus.storage', 'gen3FRLGStorage',
    'Adventure Red cartridge import: PC storage background and slot art')
  screen('menus.item_pc', 'gen3FRLGItemPc',
    'Adventure Red cartridge import: item-PC art and window geometry')
  screen('menus.berry_pouch', 'gen3BerryPouchScreen',
    'Adventure Red cartridge import: berry-pouch art and native windows')
  screen('menus.tm_case', 'gen3TMCaseScreen',
    'Adventure Red cartridge import: TM case art and native windows')
  -- The forest script labels Green as `???`. Live patched-cartridge BG0
  -- memory supplies the portrait and its right-side anchor during the
  -- Charmander dialogue; keep this identity distinct from the field sprite.
  record('ui','green.story_portrait',{
    image='assets/generated/adventure_red/portraits/portrait_007.png',
    side='right',anchor={x=160,y=32},speaker_names={'Green','???'},
    source={kind='cartridge_memory',confidence='verified',rom_sha1=Content.ROM_SHA1,
      layer='BG0',bg_control='0x1F08',crop={x=176,y=38,width=64,height=74},
      opaque_pixels=2499,
      evidence='native VRAM/PALRAM and native screen; all 2499 opaque pixels match'},
  })
  for id,map in pairs(data.maps or {}) do
    -- A partial cache may contain collision without imported elevation. Do not
    -- manufacture an empty elevation grid: the validator must keep that map
    -- unresolved until both native grids have been imported.
    local cells=type(map)=='table' and map.width and map.height and map.width*map.height or 0
    -- render-only connection strips are edge art for another map, not maps
    if type(map)=='table' and map.id and map.width and map.height
        and not map.renderOnly
        and type(map.collisionCells)=='table' and #map.collisionCells==cells
        and type(map.elevationCells)=='table' and #map.elevationCells==cells then
      local tileset=map.tileset
      if type(tileset)=='table' then tileset=tileset.id end
      record('maps',id,{runtime_id=id,width=map.width,height=map.height,cell_pixels=map.blockPx or 16,tileset=tileset,collision=map.collisionCells,elevation=map.elevationCells,terrain_confidence='verified_import',lighting_policy=(not UNTINTED_MAP_TYPES[map.mapType]) and LIGHTING_POLICY or nil,lighting_source=(not UNTINTED_MAP_TYPES[map.mapType]) and 'patched ROM day/night hook 0x088003D1' or nil})
    end
  end
  local valid,err=Content.validate(manifest)
  if not valid then error(err,0) end
  return valid
end

return Content
