-- NAME LISTS READ OFF THE CARTRIDGE AT IMPORT TIME.
--
-- Polished Crystal's scaffold used to carry speciesNames / moveNames /
-- itemNames as literal strings, copied out of the ROM by
-- tools/polished_tables.py and shipped in tools/rom_manifest_polishedcrystal.json
-- and data/generated_gen2_polishedcrystal/constants.lua.  That is game text,
-- and game text has to come from the player's own ROM.  This module reads the
-- same three tables the same way the build tool did, so the import's
-- constants.lua comes out exactly as before while nothing ships.
--
-- A manifest opts in with `layout.constantNamesFromRom = 1`; it needs the
-- PokemonNames / MoveNames / ItemNames symbols and the manifest charmap.
--
--   PokemonNames  fixed 10-byte rows, $53-terminated; `layout.speciesNameBias`
--                 dummy rows in front (Polished Crystal has one)
--   MoveNames,    variable length, each name $53-terminated, one after the
--   ItemNames     other; the count is the scaffold's own move/item order
--
-- Decoding mirrors polished_tables.py's `decode`: the manifest charmap (control
-- bytes, ngram dictionary, punctuation) first, then Gen 2's letter positions.
local Gen2RomNames = {}

local TERMINATOR = 0x53

local function decoder(charmap)
  local map = {}
  for k, v in pairs(charmap or {}) do
    local n = tonumber(k)
    if n and type(v) == "string" then map[n] = v end
  end
  return function(raw)
    local out = {}
    for i = 1, #raw do
      local b = raw[i]
      local glyph = map[b]
      if glyph then
        out[#out + 1] = glyph
      elseif b >= 0x80 and b <= 0x99 then
        out[#out + 1] = string.char(65 + b - 0x80)
      elseif b >= 0xA0 and b <= 0xB9 then
        out[#out + 1] = string.char(97 + b - 0xA0)
      elseif b == 0x7F then
        out[#out + 1] = " "
      else
        out[#out + 1] = ("{%02X}"):format(b)
      end
    end
    return table.concat(out)
  end
end

local function fixedNames(rom, sym, first, count, width, decode)
  local out = {}
  for i = 0, count - 1 do
    local raw = {}
    local base = sym.address + (first + i) * width
    for j = 0, width - 1 do
      local b = rom:byte(sym.bank, base + j)
      if b == TERMINATOR then break end
      raw[#raw + 1] = b
    end
    out[i + 1] = decode(raw)
  end
  return out
end

local function terminatedNames(rom, sym, count, decode)
  local out, raw = {}, {}
  local limit = 0x4000
  for i = 0, limit - 1 do
    if #out >= count then break end
    local b = rom:byte(sym.bank, sym.address + i)
    if b == TERMINATOR then
      out[#out + 1] = decode(raw)
      raw = {}
    else
      raw[#raw + 1] = b
    end
  end
  return out
end

-- True when the manifest asks for name lists from the ROM.
function Gen2RomNames.wanted(extractor)
  return extractor:layout("constantNamesFromRom", 0) ~= 0
end

-- Fills constants.speciesNames / moveNames / itemNames in place.  Returns
-- true once the ROM was read (so the caller stops retrying), false when the
-- ROM is not open yet.  A table that cannot be read is left absent.
function Gen2RomNames.fill(extractor, constants)
  local rom = extractor.rom
  if not rom then return false end
  local decode = decoder(extractor.manifest and extractor.manifest.charmap)
  local function try(key, fn)
    if constants[key] ~= nil then return end
    local ok, list = pcall(fn)
    if ok and type(list) == "table" and #list > 0 then constants[key] = list end
  end
  try("speciesNames", function()
    local sym = extractor:symbol("PokemonNames")
    local count = #(constants.speciesOrder or {})
    if not sym or count == 0 then return nil end
    local bias = extractor:layout("speciesNameBias", 0)
    return fixedNames(rom, sym, bias, count, 10, decode)
  end)
  try("moveNames", function()
    local sym = extractor:symbol("MoveNames")
    local count = #(constants.moveOrder or {})
    if not sym or count == 0 then return nil end
    return terminatedNames(rom, sym, count, decode)
  end)
  try("itemNames", function()
    local sym = extractor:symbol("ItemNames")
    local count = #(constants.itemOrder or {})
    if not sym or count == 0 then return nil end
    return terminatedNames(rom, sym, count, decode)
  end)
  return true
end

return Gen2RomNames
