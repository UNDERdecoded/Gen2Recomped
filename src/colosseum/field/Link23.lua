-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ITEMS USED ON A SPOT: the interaction table's method 4 (round 23).
-- From start.dol: native 17 (item, function), 0x800190D8, appends a pair to a
-- list of up to 8 (0x80391B90, count at +0x40); 0x80019070 looks an item up in
-- it and EMPTIES the list. The method-4 rows of a room run functions that only
-- call native 17 (the Pyrite police: item 500 on planes 5 / 6 / 7 -> the
-- function that opens a cell). Round 8 kept native 17's pairs for good and no
-- method-4 row ever ran. Here using an item from the bag first runs the
-- method-4 functions of the planes next to Wes (their parameters as locals),
-- then looks the item up, then empties the list (as 0x80019070).
-- RECONSTRUCTED: "next to Wes" = the trigger planes within his radius + 6
-- (the game's own gathering of method-4 rows is not read yet).

local M = {}
M.METHOD = 4
M.stats = { gathered = 0, used = 0 }

-- run the method-4 functions of the planes near the player (they register items through native 17)
function M.gather(f)
  local sc = f and f.scripts
  local p = f and f.player
  if not (sc and sc.vm and p and f.coll and f.rec and f.rec.field) then return 0 end
  sc.itemUse = {}
  local near = f.coll:triggers(p.x, p.y, p.z, (p.radius or 4) + 6, p.height)
  -- round 24: a method-4 row's id can name a PRESS-A plane (slot 4: the windmill's 0 / 1), not only a trigger
  for _, id in ipairs(require("src.colosseum.field.FieldPress").near(f.coll, p.x, p.y, p.z, (p.radius or 4) + 8, p.height)) do near[#near + 1] = { id = id } end
  local n = 0
  for _, t in ipairs(near) do
    for _, k in ipairs(f.rec.field.links or {}) do
      if k.t == t.id and k.m == M.METHOD and k.k == "script" and (sc.vm.h.funcs[k.fn] or 0) >= 0x18 then
        local pr = k.p or {}
        pcall(sc.vm.call, sc.vm, k.fn, { [0] = 0, [1] = pr[1], [2] = pr[2], [3] = pr[3], [4] = pr[4] }, { tag = "item4" })
        n = n + 1
      end
    end
  end
  M.stats.gathered = M.stats.gathered + n
  return n
end

function M.install()
  local B = require("src.colosseum.field.FieldBag")
  if B._link23 then return end
  B._link23 = true
  local use = B.use
  B.use = function(self, id)
    pcall(M.gather, self.f)
    local sc = self.f and self.f.scripts
    local hit = sc and sc.itemUse and sc.itemUse[id]
    local r = use(self, id)
    if hit then M.stats.used = M.stats.used + 1 end
    if sc then sc.itemUse = {} end -- 0x80019070 empties the list after the look-up
    return r
  end
end

return M
