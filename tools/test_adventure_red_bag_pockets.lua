-- Adventure Red's bag: 200/60/28/128/67 slots by pocket, not Gen 1's twenty in all, with or without the imported sizes.
package.path = "./?.lua;" .. package.path
require("src.core.GameVersion").set("adventure_red")
local Bag = require("src.inventory.Bag")
local function run(constants)
  local data = { constants = constants, items = {} }
  local save = { inventory = {}, bagOrder = {} }
  for i = 1, 201 do data.items["I" .. i] = { pocket = "ITEM" } end
  for i = 1, 29 do data.items["B" .. i] = { pocket = "BALL" } end
  for i = 1, 200 do assert(Bag.add(save, "I" .. i, 1, data), "item " .. i) end
  assert(not Bag.add(save, "I201", 1, data), "the 201st item must be refused")
  for i = 1, 28 do assert(Bag.add(save, "B" .. i, 1, data), "ball " .. i) end
  assert(not Bag.add(save, "B29", 1, data), "the 29th ball must be refused")
end
run({})
run({ gen3Bag = { pockets = { ITEM = 200, KEY_ITEM = 60, BALL = 28, TM_HM = 128, BERRY = 67 } } })
print("PASS adventure red bag pockets")
