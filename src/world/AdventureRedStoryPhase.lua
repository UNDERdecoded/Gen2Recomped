-- Timeline state derived from the verified Adventure Red opening script
-- graph. Location and costume remain independent of the current story era.
local Phase = {}
local rank = {
  opening_confrontation = 1, prologue_ten_years_ago = 2,
  chapter1_phantom_pokemon = 3, chapter2_missing_pokemon = 4,
}

local function advance(save, value, basis)
  save.adventureRed = save.adventureRed or {}
  local state = save.adventureRed
  if not rank[state.storyPhase] or rank[value] > rank[state.storyPhase] then
    state.storyPhase, state.storyPhaseBasis = value, basis
  end
  return state.storyPhase
end

function Phase.resolve(save)
  if not save then return 'opening_confrontation' end
  local flags = save.flags or {}
  -- 0x21 is set by S1704004 at the end of the childhood town sequence;
  -- 0x2A is set at 0x80AAD2 before the Chapter 2 card and bedroom warp.
  if flags.FLAG_G3_002A then
    advance(save, 'chapter2_missing_pokemon', 'ROM:flag_002A')
  elseif flags.FLAG_G3_0021 then
    advance(save, 'chapter1_phantom_pokemon', 'ROM:flag_0021')
  end
  local state = save.adventureRed
  if not (state and rank[state.storyPhase]) then
    -- Bounded migration for pre-fix opening saves. The original script
    -- writes 0x17F at 0x802505 before the flashback; completion flags above
    -- outrank it. Once migrated, changing an outfit never changes phase.
    if save.gen3Vars and save.gen3Vars[0x4054] == 0x17F then
      advance(save, 'prologue_ten_years_ago', 'legacy_prologue_state')
    else
      advance(save, 'opening_confrontation', 'new_game')
    end
  end
  return save.adventureRed.storyPhase
end

function Phase.enterScript(save, label)
  -- The original opening calls this shared script after the ten-years-ago
  -- caption and before warping to the bedroom. The call remains observable
  -- even when save/map objects are reused, and cannot rewind a later save.
  if save and label == 'S1496C73' then
    advance(save, 'prologue_ten_years_ago', 'ROM:S1496C73')
  end
  return Phase.resolve(save)
end

function Phase.applyPlayerRole(data, save)
  local phase = Phase.resolve(save)
  local walk = phase == 'prologue_ten_years_ago'
    and 'SPRITE_ADVENTURE_RED_CHILD' or 'SPRITE_ADVENTURE_RED'
  -- THE PLAYER'S GRAPHICS VARIABLE.  The patched ROM holds the avatar's object-event graphics id in VAR_0x4054: 383
  -- (0x17F) is the child of the opening, 0 is Red, and a scene that stars someone else sets that character's id
  -- (312 is Green, walking Viridian Forest with her Charmander at the end of Chapter 2; 256..284 are the later
  -- chapters' leads).  The id names a sheet the import already extracted as SPRITE_G3_<id>.
  local gfx = save and save.gen3Vars and tonumber(save.gen3Vars[0x4054]) or 0
  -- THE FASHION BOX.  VAR_0x408A is the outfit the box last set (the patched ROM's outfit scripts write 0 for the
  -- Original clothes and 1 for the FireRed / LeafGreen ones).  In the field Red wears the Original clothes (native
  -- avatar row 0, the plain red cap -- checked against the ROM in BizHawk) unless the box said otherwise; "FireRed &
  -- LeafGreen" is row 7, the cap with the white band, which is also the questionnaire's SPRITE_ADVENTURE_RED.  Only
  -- while Red is the one walking.
  local outfit = save and save.gen3Vars and tonumber(save.gen3Vars[0x408A]) or 0
  -- Rows 0-5 and 7-12 are Red himself (the two outfits: walking, bike, surfing, field move, fishing ...).  Every other row
  -- is somebody a scene lets the player walk as: 83 is Erika in the Celadon Gym at the end of Chapter 15, 6 is a Muk.
  local isRed = gfx < 13 and gfx ~= 6
  if phase ~= 'prologue_ten_years_ago' then -- also the fallback when a row has no sheet
    if outfit == 1 then
      walk = 'SPRITE_ADVENTURE_RED'
    elseif data and data.sprites and data.sprites['SPRITE_ADVENTURE_RED_ORIGINAL'] then
      walk = 'SPRITE_ADVENTURE_RED_ORIGINAL'
    end
  end
  if not isRed and gfx ~= 0x17F then
    local id = ('SPRITE_G3_%03d'):format(gfx)
    if data and data.sprites and data.sprites[id] then walk = id end
  end
  local field = data and data.field
  if field then
    field.playerSprites = field.playerSprites or {}
    field.playerSprites.walk = walk
    if field.playerForms and field.playerForms.boy then
      field.playerForms.boy.walk = walk
    end
  end
  return phase, walk
end

return Phase
