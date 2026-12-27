-- ADVENTURE RED'S CARTRIDGE SAVE, where it is not FireRed's.
--
-- All of it read out of the patched ROM's own code:
--   * the sector table (0x083FEC94) cuts SaveBlock1 and the PC into 0xFF0-byte chunks, not 0xF80;
--   * the loader (0x089D512C) and the writer (0x089D518C) keep 0xEC4 more bytes, RAM 0x0203C000, in what sectors 0, 4 and 13
--     leave over -- outside the checksums, so nothing on the cartridge vouches for them either;
--   * flags 0x900..0x18FF start at +0 of that block (0x09643080), variables 0x5000..0x51FF at +0x220 (0x096430C4), the
--     Pokedex's Seen and Owned bits at +0x400 and +0x510 (0x08104B04), and the bag's five pockets from +0x63C (0x094C95A4).
--   * the party set aside while another hero plays a chapter (0x0944FF04) lies over those variables: up to six 80-byte Pokemon
--     from +0x220 and their number at +0x21F, so a save holds one or the other.
local M = {}

local CHUNK = 0xFF0
local TAILS = { { id = 0, at = 0xF24 }, { id = 4, at = 0xD98 }, { id = 13, at = 0x450 } }
local SIZE = 0xEC4
local FLAGS, FIRST_FLAG, FLAG_COUNT = 0, 0x900, 0x1000
local VARS, FIRST_VAR, VAR_COUNT = 0x220, 0x5000, (0x400 - 0x220) / 2   -- (the Pokedex begins before the 512th)
local SEEN, OWNED, DEX_BITS = 0x400, 0x510, 0x110 * 8
local POCKETS = { { 0x63C, 200 }, { 0x95C, 60 }, { 0xA4C, 28 }, { 0xABC, 128 }, { 0xCBC, 67 } }

local KEPT_COUNT, KEPT, KEPT_MAX = 0x21F, 0x220, 6

local STATUS = { PSN = 0x08, BRN = 0x10, FRZ = 0x20, PAR = 0x40, TOX = 0x80, SLP = 0x02 }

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

local function put(b, at, bytes) return b:sub(1, at) .. bytes .. b:sub(at + #bytes + 1) end
local function b8(v) return string.char(math.floor(v) % 256) end
local function b16(v) return b8(v) .. b8(math.floor(v) / 256) end

-- What the cartridge works out instead of storing: the nature (without it the stats come out as a neutral one's), which of the
-- two abilities, and in a box the level.
local function complete(mon, def, data)
  local natures = (data.constants or {}).natureOrder
  if natures then mon.nature = natures[(mon.personality or 0) % 25 + 1] end
  if (def.abilities or {})[2] then mon.abilitySlot = mon.altAbility and 2 or 1 end
  local status = math.floor((mon.statusWord or 0) / 8) * 8
  if (mon.statusWord or 0) % 8 > 0 then mon.status = "SLP" end
  for name, bits in pairs(STATUS) do if status == bits then mon.status = name end end
  if not mon.level and def.growthRate and mon.exp then
    mon.level = require("src.pokemon.Growth").levelForExp(def.growthRate, mon.exp, 100, data.growth_rates)
  end
end

-- Put the extra block into a save the FireRed codec has already read.  `key` is the bag's own half-word key.
function M.apply(save, extra, cw, data, key, codec)
  for i = 0, FLAG_COUNT - 1 do
    if bit(extra, FLAGS, i) then save.flags[("FLAG_G3_%04X"):format(FIRST_FLAG + i)] = true end
  end
  local kept = u8(extra, KEPT_COUNT)
  if kept >= 1 and kept <= KEPT_MAX then
    save.arKeptParty = {}
    for i = 0, kept - 1 do
      local mon = codec.engineMon(codec.decodeBoxMon(extra, KEPT + i * codec.BOX_MON_SIZE), cw, false)
      if mon then save.arKeptParty[#save.arKeptParty + 1] = mon end
    end
  else
    for i = 0, VAR_COUNT - 1 do
      local v = u16(extra, VARS + i * 2)
      if v ~= 0 then save.gen3Vars[FIRST_VAR + i] = v end
    end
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
    if not def then return end
    if mon.nickname and tostring(def.name):lower() == mon.nickname:lower() then mon.nickname = nil end
    complete(mon, def, data)
  end
  for _, mon in pairs(save.party or {}) do plain(mon) end
  for _, mon in pairs(save.arKeptParty or {}) do plain(mon) end
  for _, box in pairs(save.boxes or {}) do for _, mon in pairs(box) do plain(mon) end end
  return unknown
end

-- ------- the way back

-- What the shared writer leaves as it was in a record that came off a cartridge, and this hack's player would notice: an item
-- taken away, a forgotten move, a hatched Egg, a name that no longer fits the species, and the stats of a party member.
-- `twins` are the records that came with the save, by personality and trainer: this story's gifts all have personality 0, so the
-- pair does not tell them apart and the shared writer hands every one of them the first one's record.
local function settle(block, at, mon, cw, data, codec, twins, isParty)
  local same = twins[("%.0f:%.0f"):format(mon.personality or -1, (mon.secretId or 0) * 65536 + (mon.otId or 0))]
  if same and #same > 1 then
    local best, score
    for _, t in ipairs(same) do
      local o, n = codec.unpackOrigins(t.mon.origins), 0
      if o.metLevel == (mon.metLevel or 0) then n = n + 1 end
      if t.mon.metLocation == (mon.metLocation or 0) then n = n + 1 end
      if cw.pokemonIndex[mon.species] == t.mon.species then n = n + 4 end
      if t.mon.experience == mon.exp then n = n + 2 end
      if not score or n > score then best, score = t, n end
    end
    block = put(block, at, best.bytes)
  end
  local moves, pp, ups = {}, {}, 0
  for i = 1, 4 do
    local mv = (mon.moves or {})[i]
    moves[i], pp[i] = mv and cw.movesIndex[mv.id] or 0, mv and mv.pp or 0
    ups = ups + math.min(3, mv and mv.ppUps or 0) * 4 ^ (i - 1)
  end
  local iv, ev = mon.ivs or {}, mon.evs or {}
  local alt = mon.altAbility
  if mon.abilitySlot then alt = mon.abilitySlot == 2 end
  local def = data.pokemon[mon.species]
  block = codec.patchBoxMon(block, at, { species = cw.pokemonIndex[mon.species], experience = mon.exp,
    friendship = math.min(255, mon.happiness or mon.friendship or def and def.friendship or 70),
    evs = { hp = ev.hp, attack = ev.attack, defense = ev.defense, speed = ev.speed, spAttack = ev.spatk, spDefense = ev.spdef },
    heldItem = mon.item and cw.itemsIndex[mon.item] or 0, moves = moves, pp = pp, ppBonuses = ups,
    ivWord = codec.packIVs({ hp = iv.hp, attack = iv.attack, defense = iv.defense, speed = iv.speed, spAttack = iv.spatk,
      spDefense = iv.spdef, isEgg = mon.isEgg, altAbility = alt }) })
  block = put(block, at + 19, b8(codec.MON_HAS_SPECIES + (mon.isEgg and codec.MON_IS_EGG or 0)))
  if def and not mon.isEgg then
    local letters = block:sub(at + 9, at + 8 + codec.NICKNAME_LENGTH):match("^[^\255]*")
    local now = codec.decodeText({ letters:byte(1, -1) })
    local name = mon.nickname or def.name
    if now:lower() ~= tostring(name):lower() then
      block = put(block, at + 8, codec.encodeText(name, codec.NICKNAME_LENGTH))
    end
  end
  if isParty then
    block = put(block, at + 80, b8(STATUS[mon.status] or 0) .. "\0\0\0")
    local st = mon.stats or {}
    for i, v in ipairs({ mon.maxHp or st.hp, st.attack, st.defense, st.speed, st.spatk, st.spdef }) do
      block = put(block, at + 86 + i * 2, b16(math.max(0, math.min(65535, v or 0))))
    end
  end
  return block
end

-- The extra block for `save`, over the one it came with.  Returns it and what would not fit.
local function buildExtra(save, dex, inventory, extra, cw, data, key, codec, owner, twins)
  local lost = {}
  local bytes = { extra:byte(1, SIZE) }
  local function set16(at, v) bytes[at + 1], bytes[at + 2] = v % 256, math.floor(v / 256) % 256 end
  local function setBit(at, i, on)
    local k, m = at + math.floor(i / 8) + 1, 2 ^ (i % 8)
    if (math.floor(bytes[k] / m) % 2 == 1) ~= on then bytes[k] = bytes[k] + (on and m or -m) end
  end

  for i = 0, FLAG_COUNT - 1 do setBit(FLAGS, i, save.flags[("FLAG_G3_%04X"):format(FIRST_FLAG + i)] and true or false) end

  local kept = save.arKeptParty or {}
  bytes[KEPT_COUNT + 1] = math.min(#kept, KEPT_MAX)
  for i = 0, VAR_COUNT - 1 do
    set16(VARS + i * 2, #kept == 0 and math.floor(tonumber((save.gen3Vars or {})[FIRST_VAR + i]) or 0) % 65536 or 0)
  end

  -- a number is seen or owned when any of the species that share it is
  local seen, owned = {}, {}
  for id, def in pairs(data.pokemon or {}) do
    local n = type(def) == "table" and tonumber(def.dex)
    if n and n > 0 and n <= DEX_BITS then
      owned[n] = owned[n] or (dex.owned or {})[id] and true or false
      seen[n] = seen[n] or owned[n] or (dex.seen or {})[id] and true or false
    end
  end
  for n, on in pairs(seen) do setBit(SEEN, n - 1, on or owned[n]) end
  for n, on in pairs(owned) do setBit(OWNED, n - 1, on) end

  -- the bag: the player's own order first, then whatever that does not name
  local names, order, placed, rest = codec.POCKET_ORDER, {}, {}, {}
  for _, id in ipairs(save.bagOrder or {}) do
    if not placed[id] and (tonumber(inventory[id]) or 0) > 0 then placed[id] = true; order[#order + 1] = id end
  end
  for id, n in pairs(inventory) do if not placed[id] and (tonumber(n) or 0) > 0 then rest[#rest + 1] = id end end
  table.sort(rest, function(a, b) return (cw.itemsIndex[a] or 0) < (cw.itemsIndex[b] or 0) end)
  for _, id in ipairs(rest) do order[#order + 1] = id end
  local bxor = require("bit").bxor
  for i, p in ipairs(POCKETS) do
    local slot = 0
    for _, id in ipairs(order) do
      local index, def = cw.itemsIndex[id], cw.itemDefs[id]
      if index and def and def.pocket == names[i] then
        if slot < p[2] then
          set16(p[1] + slot * 4, index)
          set16(p[1] + slot * 4 + 2, bxor(math.min(999, math.floor(inventory[id])), key))
        else lost[#lost + 1] = id end
        slot = slot + 1
      end
    end
    for k = slot, p[2] - 1 do set16(p[1] + k * 4, 0); set16(p[1] + k * 4 + 2, key) end
  end
  for _, id in ipairs(order) do
    local def = cw.itemDefs[id]
    if not (cw.itemsIndex[id] and def and def.pocket) then lost[#lost + 1] = id end
  end

  local parts = {}
  for i = 1, SIZE do parts[i] = string.char(bytes[i]) end
  local out = table.concat(parts)
  for i = 1, math.min(#kept, KEPT_MAX) do
    local at = KEPT + (i - 1) * codec.BOX_MON_SIZE
    out = settle(put(out, at, codec.buildBoxMon(kept[i], cw, owner)), at, kept[i], cw, data, codec, twins)
  end
  return out, lost
end

-- A shiny caught here was matched against the visible half of the trainer's ID; the cartridge counts the secret half too, so it
-- gets the nearest personality that sparkles there (and keeps its gender, its ability and, where it can, its nature).
local function sparkle(mon, player)
  local secret = math.floor(tonumber(player and player.secretId) or 0)
  if type(mon) ~= "table" or mon.secretId or secret == 0 or not mon.personality
     or not require("src.pokemon.Pokemon").isShiny(mon) then return mon end
  local Stats, out = require("src.pokemon.Stats"), {}
  for k, v in pairs(mon) do out[k] = v end
  local id = (mon.otId or player.id or 0) + secret * 65536
  if not Stats.isShinyGen3(mon.personality, id) then
    out.personality = Stats.shinyPersonality(mon.personality, id, function() return 1 end)
  end
  return out
end

-- save table -> cartridge image.  Onto the image it was imported from when there is one, so everything this port does not
-- model comes back untouched; a playthrough begun here starts from an empty one.
function M.encode(save, data, codec)
  local cw = codec.crosswalks(data)
  local image = save.rawImport
  local own = type(image) == "string" and #image == codec.SAVE_SIZE
  if not own then image = codec.blank() end
  local current = assert(codec.currentSlot(image))
  local blocks = assert(codec.readBlocks(image))
  local extra = own and M.extra(image, current) or ("\0"):rep(SIZE)

  local st, twins = codec.fields.storage, {}
  local function remember(source, at)
    local mon = codec.decodeBoxMon(source, at)
    if mon.empty then return end
    local id = ("%.0f:%.0f"):format(mon.personality, mon.otId)
    twins[id] = twins[id] or {}
    table.insert(twins[id], { mon = mon, bytes = source:sub(at + 1, at + codec.BOX_MON_SIZE) })
  end
  local team = codec.fields.party
  for i = 0, team.size - 1 do remember(blocks.block1, team.start + i * team.monSize) end
  for i = 0, st.boxCount * st.boxCapacity - 1 do remember(blocks.storage, st.boxes + i * st.boxMonSize) end
  for i = 0, KEPT_MAX - 1 do
    if i < u8(extra, KEPT_COUNT) then remember(extra, KEPT + i * codec.BOX_MON_SIZE) end
  end

  local rest = {}
  for k, v in pairs(save) do rest[k] = v end
  rest.pokedex, rest.inventory = nil, nil   -- the hack leaves FireRed's own Pokedex and bag empty
  local party, boxes, kept = {}, {}, {}
  for i, mon in ipairs(save.party or {}) do party[i] = sparkle(mon, save.player) end
  for i, mon in ipairs(save.arKeptParty or {}) do kept[i] = sparkle(mon, save.player) end
  for b, box in pairs(save.boxes or {}) do
    boxes[b] = {}
    for k, v in pairs(box) do boxes[b][k] = type(k) == "number" and sparkle(v, save.player) or v end
  end
  rest.party, rest.boxes, rest.arKeptParty = party, boxes, kept
  local out = codec.applyBlocks(blocks, rest, cw)
  local b1, b2, pc, f = out.block1, out.block2, out.storage, codec.fields

  for i, mon in ipairs(party) do
    if i <= f.party.size then b1 = settle(b1, f.party.start + (i - 1) * f.party.monSize, mon, cw, data, codec, twins, true) end
  end
  for b = 1, st.boxCount do
    for slot, mon in pairs(boxes[b] or {}) do
      if type(slot) == "number" and slot <= st.boxCapacity then
        pc = settle(pc, st.boxes + ((b - 1) * st.boxCapacity + slot - 1) * st.boxMonSize, mon, cw, data, codec, twins)
      end
    end
  end

  -- WHERE TO CONTINUE.  A cartridge save also holds the map's cast and the camera as they were, which this port has no bytes for;
  -- CONTINUE_GAME_WARP (SaveBlock2+9 bit 0) makes the game walk in at SaveBlock1+0xC instead of restoring them.
  local maps = data.maps or {}
  local function warp(at, id, x, y)
    local def = id and maps[id]
    local group, number = def and tonumber(def.group), def and tonumber(def.number)
    if not (group and number and x and y) then return false end
    b1 = put(b1, at, b8(group) .. b8(number) .. "\255\0" .. b16(x) .. b16(y))
    return true
  end
  local p = save.player or {}
  if not warp(0xC, p.map, p.x, p.y) then error("the place this game was saved in is not on the cartridge") end
  if u8(b2, 9) % 2 == 0 then b2 = put(b2, 9, b8(u8(b2, 9) + 1)) end
  local dyn = save.gen3DynamicWarp
  if dyn and dyn.map then warp(0x14, dyn.map, dyn.x, dyn.y) end
  local heals = (data.constants or {}).gen3HealLocations or {}
  local heal = heals[tonumber(save.gen3RespawnIndex) or 0] or not own and heals[1]
  if heal then warp(0x1C, heal.map, heal.x, heal.y) end
  if save.digWarp then warp(0x24, save.digWarp.id, save.digWarp.x, save.digWarp.y) end
  if not own then b2 = put(put(b2, 0xAC, "\1"), 0x14, "\1") end   -- not Ruby or Sapphire; text at medium speed

  local owner = { id = p.id, secretId = p.secretId, name = p.name, defaults = codec.saveDefaults(blocks) }
  local key = codec.encryptionKey(b2) % 65536
  local lost
  extra, lost = buildExtra(rest, save.pokedex or {}, save.inventory or {}, extra, cw, data, key, codec, owner, twins)

  -- into the other slot, one save on, as the game does; then the extra block into that slot's three tails
  local target = 1 - blocks.slot
  image = codec.writeSlot(image, target, { block1 = b1, block2 = b2, storage = pc }, (blocks.counter + 1) % 4294967296)
  local written, at = codec.readSlot(image, target), 0
  for _, t in ipairs(TAILS) do
    image = put(image, written.byId[t.id].base + t.at, extra:sub(at + 1, at + CHUNK - t.at))
    at = at + CHUNK - t.at
  end
  return image, lost
end

return M
