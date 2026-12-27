-- Adventure Red's extra cartridge save block (src/save_convert/AdventureRedSave.lua), on made-up bytes.
package.path = "./?.lua;" .. package.path
package.loaded.bit = package.loaded.bit or select(2, pcall(require, "bit"))
local Red = require("src.save_convert.AdventureRedSave")

local layout = Red.layout({ saveBlock1Size = 0x3D68, saveBlock2Size = 0xF24, pokemonStorageSize = 0x83D0 })
local function total(from, to) local n = 0; for i = from, to do n = n + layout.sectors[i].size end return n end
assert(#layout.sectors == 14, "fourteen sectors")
assert(total(1, 1) == 0xF24 and total(2, 5) == 0x3D68 and total(6, 14) == 0x83D0, "the blocks keep their sizes")

local block = {}
for i = 1, 0xEC4 do block[i] = 0 end
local function u16(at, v) block[at + 1], block[at + 2] = v % 256, math.floor(v / 256) end
block[0x32 + 1] = 2                      -- flag 0x900 + 0x32*8 + 1
u16(0x220 + 7 * 2, 513)                  -- variable 0x5007
block[0x400 + 1], block[0x510 + 1] = 5, 1 -- seen 1 and 3, owned 1
local key = 0x1234
u16(0x63C, 13); u16(0x63E, require("bit").bxor(27, key))
u16(0xA4C, 4); u16(0xA4E, require("bit").bxor(5, key))
u16(0xCBC, 999); u16(0xCBE, require("bit").bxor(1, key))
local parts = {}
for i = 1, #block do parts[i] = string.char(block[i]) end
block = table.concat(parts)

-- scattered over the tails of sectors 0, 4 and 13, and put back together
local file = ("\170"):rep(0xF24) .. block:sub(1, 0xCC) .. ("\170"):rep(0x10)
  .. ("\170"):rep(0xD98) .. block:sub(0xCD, 0x324) .. ("\170"):rep(0x10)
  .. ("\170"):rep(0x450) .. block:sub(0x325) .. ("\170"):rep(0x10)
local extra = Red.extra(file, { byId = { [0] = { base = 0 }, [4] = { base = 0x1000 }, [13] = { base = 0x2000 } } })
assert(extra == block, "the extra block comes back whole")

local save = { flags = { FLAG_G3_0021 = true }, gen3Vars = {}, party = { { species = "PIKA", nickname = "PIKA" }, { species = "PIKA", nickname = "Sparky" } } }
local data = { pokemon = { PIKA = { name = "Pika", dex = 1, index = 25 }, MEGA = { name = "Mega", dex = 1, index = 900 }, OTHER = { name = "Other", dex = 3, index = 27 } } }
local unknown = Red.apply(save, extra, { itemsByIndex = { [13] = "POTION", [4] = "POKE_BALL" } }, data, key)
assert(save.flags.FLAG_G3_0A91 and save.flags.FLAG_G3_0021, "flags above 0x900 join the others")
assert(save.gen3Vars[0x5007] == 513, "variables from 0x5000")
assert(save.pokedex.seen.PIKA and save.pokedex.seen.OTHER and save.pokedex.owned.PIKA, "the Pokedex")
assert(not save.pokedex.seen.MEGA and not save.pokedex.owned.OTHER, "a form that shares the number is not listed")
assert(save.inventory.POTION == 27 and save.inventory.POKE_BALL == 5, "the bag, unlocked with its key")
assert(#unknown == 1 and unknown[1] == 999, "an unknown item is reported")
assert(save.party[1].nickname == nil and save.party[2].nickname == "Sparky", "only a real nickname stays")
print("Adventure Red save import: PASS")
