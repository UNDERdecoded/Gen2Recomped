-- e3ds5: Emerald 3DS's ADDED content, applied to the generators' input tree.
--
-- Newer Emerald 3DS (dev 3410f93) adds content as decomp patches
-- (patches/pokeemerald 0097 Jirachi, 0098 Celebi's shrine in Ever Grande,
-- 0099 the Abandoned Ship's Old Sea Map).  Its release recipe carries what
-- they add to the voxel inputs the way upstream's tools/gen_recipe.py
-- voxel_inputs() allows: a tileset file a patch EXTENDS is its original,
-- rebuilt from the player's ROM, followed by the appended tail; a palette
-- filling a slot the original leaves empty (all zero) is carried whole.
-- The mod carries the same thing, converted once from the public patches
-- (scratch tools conv_added.py, like convert_recipe.py for the .vtree
-- files) into lib/bake/recipes/added.vtree: zlib'd JSON whose literal pool
-- holds only Zallax's added bytes; every original byte is referenced ("B",
-- bytes of the file the ROM rebuilt), and each original is checked by size
-- and CRC before anything is appended.
--
-- Entry ops: {"B", offset, length}  bytes of the original (ROM-built) file
--            {"L", literal_offset, length}  bytes from the literal pool
--
-- The added MAPS (Victory Road's hidden passage and chamber, Meteor Falls'
-- Jirachi chamber, the Abandoned Ship's three new rooms) are not carried:
-- the game this launcher plays is the retail Emerald, which has no way into
-- them, so they are never baked.
--
-- Used only with the EVER GRANDE: EMERALD 3DS option (Bake.run
-- opts.evergrande == "e3ds"); RETAIL bakes the tree exactly as the ROM has it.

local V = ...
local json = V.require("bake/json")
local recipe = V.require("bake/recipe")
local ssub, schar, sbyte, concat = string.sub, string.char, string.byte, table.concat

local added = {}

added.FORMAT = "e3ds-added-1"
added.PATH = "lib/bake/recipes/added.vtree"

local function unhex(s)
  local out, n = {}, 0
  for i = 1, #s, 2 do
    n = n + 1
    out[n] = schar(tonumber(ssub(s, i, i + 1), 16))
  end
  return concat(out)
end

-- added.load(blob, inflate) -> { source, entries = {{path, base_size,
-- base_crc, size, crc, ops}}, literals = bytes }
function added.load(blob, inflate)
  local doc = json.decode(inflate(blob))
  if type(doc) ~= "table" or doc.format ~= added.FORMAT then
    error("RecipeError: not an Emerald 3DS added-content file", 0)
  end
  return { source = doc.source, entries = doc.entries or {}, literals = unhex(doc.literals or "") }
end

-- One entry over the original file's bytes.
function added.build_entry(entry, base, literals)
  if #base ~= entry.base_size or recipe.crc32(base) ~= entry.base_crc then
    error(("RecipeError: %s is not the original Emerald 3DS extends (size %d/%d)")
      :format(entry.path, #base, entry.base_size), 0)
  end
  local parts = {}
  for _, op in ipairs(entry.ops) do
    local kind, off, length = op[1], op[2], op[3]
    if kind == "B" then
      if off < 0 or off + length > #base then error(("RecipeError: %s: range out of bounds"):format(entry.path), 0) end
      parts[#parts + 1] = ssub(base, off + 1, off + length)
    elseif kind == "L" then
      if off < 0 or off + length > #literals then error(("RecipeError: %s: literal out of bounds"):format(entry.path), 0) end
      parts[#parts + 1] = ssub(literals, off + 1, off + length)
    else
      error(("RecipeError: %s: unknown operation %s"):format(entry.path, tostring(kind)), 0)
    end
  end
  local data = concat(parts)
  if #data ~= entry.size or recipe.crc32(data) ~= entry.crc then
    error(("RecipeError: %s does not match the expected result (size %d/%d)"):format(entry.path, #data, entry.size), 0)
  end
  return data
end

-- Apply every entry to the tree (the files vtree.build_tree wrote).
-- Returns the number of files changed.
function added.apply(tree, doc)
  local n = 0
  for _, entry in ipairs(doc.entries) do
    local base = tree:read(entry.path)
    if not base then error(("RecipeError: %s is not in the input tree"):format(entry.path), 0) end
    tree:write(entry.path, added.build_entry(entry, base, doc.literals))
    n = n + 1
  end
  return n
end

-- ── Mauville Gym's electric gates (3410f93 reads their two frames) ───────
-- The v0.4.0 recipe the mod ships has no entry for
-- data/tilesets/secondary/mauville_gym/anim/electric_gates/{0,1}.4bpp, so
-- they are read straight out of the player's ROM.  tileset_anims.c lays
-- them out as Frame0[0x200] Frame1[0x200] and a pointer table {&Frame0,
-- &Frame1} just after; the static tileset holds frame 0's first 8 tiles
-- (mauville_gym tiles 144-151), which is how the frames are told apart
-- from every other pointer pair.  Exactly one match is required.
local GATE = 0x200
local ROM_BASE = 0x08000000

local function u32(rom, off)
  local a, b, c, d = sbyte(rom, off + 1, off + 4)
  return a + b * 256 + c * 65536 + d * 16777216
end

function added.find_electric_gates(rom, gym_tiles)
  local head = ssub(gym_tiles, 144 * 32 + 1, 152 * 32)
  if #head ~= 256 then return nil, "mauville_gym tiles too short" end
  local hits = {}
  local from = 1
  while true do
    local at = string.find(rom, head, from, true)
    if not at then break end
    local o = at - 1
    from = at + 1
    if o % 4 == 0 then
      -- the pointer pair (o, o + 0x200) somewhere in the next 4 frames' span
      for p = o + 2 * GATE, math.min(#rom - 8, o + 4 * GATE - 4), 4 do
        if u32(rom, p) == ROM_BASE + o and u32(rom, p + 4) == ROM_BASE + o + GATE then
          hits[#hits + 1] = o
          break
        end
      end
    end
  end
  if #hits ~= 1 then return nil, ("found %d candidates for the electric gates"):format(#hits) end
  return hits[1]
end

function added.electric_gates(rom, tree)
  local dir = "data/tilesets/secondary/mauville_gym/"
  local tiles = tree:read(dir .. "tiles.4bpp")
  if not tiles then return nil, "no mauville_gym tiles" end
  local o, why = added.find_electric_gates(rom, tiles)
  if not o then return nil, why end
  for f = 0, 1 do
    tree:write(dir .. "anim/electric_gates/" .. f .. ".4bpp", ssub(rom, o + f * GATE + 1, o + (f + 1) * GATE))
  end
  return o
end

return added
