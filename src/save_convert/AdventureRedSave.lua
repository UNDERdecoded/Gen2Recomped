-- ADVENTURE RED'S CARTRIDGE SAVE, where it is not FireRed's.
--
-- All of it read out of the patched ROM's own code:
--   * the sector table (0x083FEC94) cuts SaveBlock1 and the PC into 0xFF0-byte chunks, not 0xF80;
--   * the loader (0x089D512C) and the writer (0x089D518C) keep 0xEC4 more bytes, RAM 0x0203C000, in what sectors 0, 4 and 13
--     leave over -- outside the checksums, so nothing on the cartridge vouches for them either;
--   * flags 0x900..0x18FF start at +0 of that block (0x09643080), variables 0x5000..0x51FF at +0x220 (0x096430C4), the
--     Pokedex's Seen and Owned bits at +0x400 and +0x510 (0x08104B04), and the bag's five pockets from +0x63C (0x094C95A4).
local M = {}

local CHUNK = 0xFF0
local TAILS = { { id = 0, at = 0xF24 }, { id = 4, at = 0xD98 }, { id = 13, at = 0x450 } }
local SIZE = 0xEC4
local FLAGS, FIRST_FLAG, FLAG_COUNT = 0, 0x900, 0x1000
local VARS, FIRST_VAR, VAR_COUNT = 0x220, 0x5000, (0x400 - 0x220) / 2   -- (the Pokedex begins before the 512th)
local SEEN, OWNED, DEX_BITS = 0x400, 0x510, 0x110 * 8
local POCKETS = { { 0x63C, 200 }, { 0x95C, 60 }, { 0xA4C, 28 }, { 0xABC, 128 }, { 0xCBC, 67 } }

local function u8(b, o) return b:byte(o + 1) or 0 end
local function u16(b, o) return u8(b, o) + u8(b, o + 1) * 256 end
local function bit(b, at, i) return math.floor(u8(b, at + math.floor(i / 8)) / 2 ^ (i % 8)) % 2 == 1 end

-- The FireRed layout with this cartridge's sector table, as a table of its own.
function M.layout(layout)
  local out = {}
  for k, v in pairs(layout) do out[k] = v end
  local rows = { { offset = 0, size = 0xF24 } }
  for i = 0, 2 do rows[#rows + 1] = { offset = i * CHUNK, size = CHUNK } end
  rows[#rows + 1] = { offset = 3 * CHUNK, size = 0xD98 }
  for i = 0, 7 do rows[#rows + 1] = { offset = i * CHUNK, size = CHUNK } end
  rows[#rows + 1] = { offset = 8 * CHUNK, size = 0x450 }
  out.sectors = rows
  return out
end

-- The letters a name can be typed with.
function M.charmap()
  local map = { ["0"] = " ", ["171"] = "!", ["172"] = "?", ["173"] = ".", ["174"] = "-", ["176"] = "…", ["177"] = "“", ["178"] = "”",
    ["179"] = "‘", ["180"] = "’", ["181"] = "♂", ["182"] = "♀", ["184"] = ",", ["186"] = "/", ["27"] = "é" }
  for i = 0, 9 do map[tostring(161 + i)] = tostring(i) end
  for i = 0, 25 do
    map[tostring(187 + i)] = string.char(65 + i)
    map[tostring(213 + i)] = string.char(97 + i)
  end
  return map
end

-- The 0xEC4 bytes, out of the slot the game would load.
function M.extra(bytes, current)
  local parts = {}
  for i, t in ipairs(TAILS) do
    local base = current.byId[t.id].base
    parts[i] = bytes:sub(base + t.at + 1, base + CHUNK)
  end
  local out = table.concat(parts)
  assert(#out == SIZE, "Adventure Red's extra save block has the wrong size")
  return out
end

-- Put the extra block into a save the FireRed codec has already read.  `key` is the bag's own half-word key.
function M.apply(save, extra, cw, data, key)
  for i = 0, FLAG_COUNT - 1 do
    if bit(extra, FLAGS, i) then save.flags[("FLAG_G3_%04X"):format(FIRST_FLAG + i)] = true end
  end
  for i = 0, VAR_COUNT - 1 do
    local v = u16(extra, VARS + i * 2)
    if v ~= 0 then save.gen3Vars[FIRST_VAR + i] = v end
  end

  -- several species share one number here (forms, Megas): the first of them is the one the Pokedex lists
  local species, at = {}, {}
  for id, def in pairs(data.pokemon or {}) do
    local n, index = type(def) == "table" and tonumber(def.dex), type(def) == "table" and tonumber(def.index)
    if n and n > 0 and index and (not at[n] or index < at[n]) then species[n], at[n] = id, index end
  end
  save.pokedex = { seen = {}, owned = {} }
  for n, id in pairs(species) do
    if n <= DEX_BITS then
      if bit(extra, SEEN, n - 1) then save.pokedex.seen[id] = true end
      if bit(extra, OWNED, n - 1) then save.pokedex.owned[id] = true; save.pokedex.seen[id] = true end
    end
  end

  save.inventory, save.bagOrder = {}, {}
  local unknown = {}
  for _, p in ipairs(POCKETS) do
    for slot = 0, p[2] - 1 do
      local o = p[1] + slot * 4
      local index = u16(extra, o)
      if index ~= 0 then
        local id, count = cw.itemsByIndex[index], require("bit").bxor(u16(extra, o + 2), key)
        if not id then unknown[#unknown + 1] = index
        elseif count > 0 then
          if not save.inventory[id] then save.bagOrder[#save.bagOrder + 1] = id end
          save.inventory[id] = (save.inventory[id] or 0) + count
        end
      end
    end
  end

  -- a Pokemon nobody named carries its species' name in the save; kept as a nickname it would outlive an evolution
  local function plain(mon)
    local def = type(mon) == "table" and data.pokemon and data.pokemon[mon.species]
    if def and mon.nickname and tostring(def.name):lower() == mon.nickname:lower() then mon.nickname = nil end
  end
  for _, mon in pairs(save.party or {}) do plain(mon) end
  for _, box in pairs(save.boxes or {}) do for _, mon in pairs(box) do plain(mon) end end
  return unknown
end

return M
