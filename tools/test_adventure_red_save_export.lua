-- An Adventure Red playthrough written as a cartridge save and read back, with a real imported cache.
package.path = "./?.lua;" .. package.path
local dir = os.getenv("POKEPORT_DATA_DIR")
if not dir then print("SKIP: set POKEPORT_DATA_DIR to an Adventure Red cache") return end
local function load(name) return assert(loadfile(dir .. "/" .. name .. ".lua"))() end
local Codec, Red = require("src.save_convert.Gen3Save"), require("src.save_convert.AdventureRedSave")
require("src.core.GameVersion").set("adventure_red")
local data = {}
for _, name in ipairs({ "pokemon", "moves", "items", "maps", "constants" }) do data[name] = load(name) end
local layout = Red.layout(load("save_layout"))
Codec.setLayout(layout, layout.substructOrders, layout.fields, "adventure_red")
Codec.setCharmap(Red.charmap())

local function mon(species, level, exp, extra)
  local out = { species = species, level = level, exp = exp, personality = 123456789, happiness = 200, hp = 30, maxHp = 40, metLevel = 5,
    ivs = { hp = 1, attack = 2, defense = 3, speed = 4, spatk = 5, spdef = 6 }, evs = { hp = 9, attack = 8, defense = 7, speed = 6, spatk = 5, spdef = 4 },
    stats = { hp = 40, attack = 11, defense = 12, speed = 13, spatk = 14, spdef = 15 }, moves = { { id = "TACKLE", pp = 7, ppUps = 2 } } }
  for k, v in pairs(extra or {}) do out[k] = v end
  return out
end
local save = {
  player = { name = "Red", gender = "boy", id = 10992, secretId = 39697, map = "MAP_G03_N10", x = 6, y = 32 },
  money = 948303, playTime = 3725, currentBox = 2,
  party = { mon("BULBASAUR", 20, 5460, { nickname = "Evani", item = "POTION", status = "PAR" }), mon("PIKACHU", 10, 1000) },
  boxes = { {}, { [4] = mon("SNORLAX", 35, 53593) } }, arKeptParty = { mon("ABRA", 12, 973) },
  inventory = { POTION = 27, MASTER_BALL = 80, HM01 = 1, TM_CASE = 1 }, bagOrder = { "MASTER_BALL", "POTION" }, pcItems = { POTION = 3 },
  flags = { FLAG_G3_0021 = true, FLAG_G3_10C8 = true, FLAG_G3_0A00 = false }, gen3Vars = { [0x4055] = 7 },
  pokedex = { seen = { ABRA = true }, owned = { SNORLAX = true } },
}
local function read(image)
  local out = Codec.decode(image, data)
  local current = assert(Codec.currentSlot(image))
  Red.apply(out, Red.extra(image, current), Codec.crosswalks(data), data, Codec.encryptionKey(Codec.readBlocks(image).block2) % 65536, Codec)
  return out
end
local image, lost = Red.encode(save, data, Codec)
assert(#image == 131072 and #lost == 0, "a whole save, nothing left out")
for round = 1, 2 do
  local got = read(image)
  assert(got.player.name == "Red" and got.player.id == 10992 and got.player.secretId == 39697 and got.money == 948303, "the player")
  assert(got.player.map == "MAP_G03_N10" and got.player.x == 6 and got.player.y == 32, "the place")
  assert(got.inventory.POTION == 27 and got.inventory.MASTER_BALL == 80 and got.inventory.HM01 == 1 and got.pcItems.POTION == 3, "the items")
  assert(got.flags.FLAG_G3_0021 and got.flags.FLAG_G3_10C8 and not got.flags.FLAG_G3_0A00 and got.gen3Vars[0x4055] == 7, "the story")
  assert(got.pokedex.seen.ABRA and got.pokedex.owned.SNORLAX and not got.pokedex.owned.ABRA, "the Pokedex")
  local a, b, c, kept = got.party[1], got.party[2], got.boxes[2][4], got.arKeptParty[1]
  assert(a.nickname == "Evani" and a.item == "POTION" and a.status == "PAR" and a.level == 20 and a.moves[1].ppUps == 2 and a.happiness == 200, "the party")
  assert(b.nickname == nil and b.item == nil and b.species == "PIKACHU", "the second one")
  assert(c.species == "SNORLAX" and c.level == 35 and c.ivs.spdef == 6 and c.evs.hp == 9, "the box, with its level worked out")
  assert(kept.species == "ABRA" and kept.level == 12, "the party set aside")
  assert(a.nature == data.constants.natureOrder[123456789 % 25 + 1], "the nature")
  -- onto itself: an item taken away and a flag cleared must not come back
  a.item, got.flags.FLAG_G3_10C8, got.inventory.POTION = nil, nil, 4
  image = Red.encode(got, data, Codec)
  got = read(image)
  assert(got.party[1].item == nil and not got.flags.FLAG_G3_10C8 and got.inventory.POTION == 4, "what was taken away stays away")
  got.party[1].item, got.flags.FLAG_G3_10C8, got.inventory.POTION = "POTION", true, 27
  image = Red.encode(got, data, Codec)
end
print("Adventure Red save export: PASS")
