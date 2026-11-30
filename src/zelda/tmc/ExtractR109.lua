-- Round 109: two gaps of the NPC import that kept BIG_GORON ($4C, src/npc/bigGoron.c) from being drawn.
--
--   * gNPCDefinitions[$4C] is MULTI_FORM: its sub-table gNPCDefinition_4C is indexed by the entity's type with no
--     terminator, and its type-0 entry is empty (type 0 is the BG-drawn body, no sprite) -- Extract's npcs step stops
--     at the first entry of type 0 / 2, so the whole table was dropped.  A multi-form definition left with no form is
--     read again here by index up to the next sub-table in the ROM (the cartridge's own bound: the tables lie one after
--     another), keeping the type-1 entries.  Definitions that already had forms are not touched.
--   * a sprite named by an NPC definition that has neither an animation nor a frame table in gSpritePtrs (BIG_GORON's
--     parts are drawn by frameIndex alone, fixed gfx) was not imported at all; it is read as an OAM-only sprite (its
--     gFrameObjLists frames), as Extract already does for the sprites past gSpritePtrs' end.
-- Only addresses / layouts live here; every value is read from the player's ROM at import.
local bit = require("bit")
local band, rshift = bit.band, bit.rshift
local Layout = require("src.zelda.tmc.Layout")

local X = {}

local function npcDef(rom, p)
  local b0, hitbox, g = rom:u8(p), rom:u8(p + 1), rom:u16(p + 2)
  local s0, s1 = rom:u16(p + 4), rom:u16(p + 6)
  return {
    type = band(b0, 3), hitbox = hitbox,
    gfx = band(g, 0x3FF), gfxType = band(rshift(g, 10), 3),
    palette = band(s0, 0x3FF), shadow = band(rshift(s0, 12), 3),
    sprite = band(s1, 0x3FF), priority = band(rshift(s1, 10), 7), draw = band(rshift(s1, 13), 7),
  }
end
X.npcDef = npcDef

-- the multi-form sub-tables' addresses, sorted
local function subTables(rom)
  local t, seen = {}, {}
  for i = 0, Layout.NPC_COUNT - 1 do
    local p = Layout.gNPCDefinitions + 8 * i
    if band(rom:u8(p), 3) == 2 then
      local s = rom:ptr(p + 4)
      if s and not seen[s] then seen[s] = true t[#t + 1] = s end
    end
  end
  table.sort(t)
  return t
end

-- fills the empty multi-form definitions; returns the ids it filled
function X.fillForms(rom, manifest)
  local defs = manifest.npcDefs
  if not defs then return {} end
  local subs = subTables(rom)
  local filled = {}
  for i = 0, Layout.NPC_COUNT - 1 do
    local d = defs[i]
    if d and d.type == 2 and next(d.forms or {}) == nil then
      local sub = rom:ptr(Layout.gNPCDefinitions + 8 * i + 4)
      if sub then
        local stop = Layout.gNPCDefinitions
        for _, s in ipairs(subs) do if s > sub then stop = math.min(stop, s) break end end
        local forms = {}
        local k = 0
        while sub + 8 * k + 8 <= stop and k < 32 do
          local f = npcDef(rom, sub + 8 * k)
          if f.type == 1 then forms[k] = f end
          k = k + 1
        end
        if next(forms) ~= nil then d.forms = forms filled[#filled + 1] = i end
      end
    end
  end
  return filled
end

-- the OAM-only sprites the NPC definitions name; `extractOamSprite(rom, store, i)` is Extract's
function X.npcSprites(rom, store, manifest, extractOamSprite)
  local want = {}
  for _, d in pairs(manifest.npcDefs or {}) do
    if d.type == 1 then want[d.sprite] = true end
    for _, f in pairs(d.forms or {}) do want[f.sprite] = true end
  end
  local added = {}
  for s in pairs(want) do
    if s and s > 0 and s < Layout.SPRITE_COUNT and not manifest.sprites[s] then
      local p = Layout.gSpritePtrs + 16 * s
      if rom:u32(p) == 0 and rom:u32(p + 4) == 0 then
        local ok, name = pcall(extractOamSprite, rom, store, s)
        if ok and name then manifest.sprites[s] = name added[#added + 1] = s end
      end
    end
  end
  table.sort(added)
  return added
end

function X.run(rom, store, manifest, extractOamSprite)
  local filled = X.fillForms(rom, manifest)
  local added = X.npcSprites(rom, store, manifest, extractOamSprite)
  manifest.r109 = { forms = filled, sprites = added }
end

return X
