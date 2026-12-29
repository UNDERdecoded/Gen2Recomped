-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- NATIVE 208: A SPOT THAT WANTS AN ITEM OPENS THE BAG ON KEY ITEMS (-- cpitemuse1, user bug 2026-12-28: "WHen placing
-- the gear it's not opening my key item bag slot like it's supposed to automatically"). No disc data here.
--
-- FROM THE DISC'S SCRIPTS (every room's interaction rows read in the kit, scan_iu1): each spot where an item is used
-- has a method-4 row (its function registers the item through native 17: Link23) AND a press-A row (method 3) whose
-- function shows the spot's line and then calls native 208 (no arguments, result unused) while the spot still wants
-- its item. The ten press-A functions that call it:
--   M2_windmill_1F fn 16 (plane 0: the windmill's GEAR / MACHINE PART 532 -> fn 12 via fn 13),
--   M2_police_1F fns 28 / 29 / 30 (the cells, key 500), M2_building_1F fn 17 (501), M4_out fn 32 (503-507),
--   M4_train_1F fn 11 (508, two planes), D1_out fn 10 (509), D1_labo_1F fn 10 (510), D1_labo_B1 fns 15 / 17 (511, the
--   disk reader), D4_dome_9 fns 16 / 18 / 19 / 20 (the four slots, 533-536).
-- CAUSE (port): native 208 had no handler (ScriptVM logged "native 208 not handled" once and went on), so pressing A
-- only showed the line; the player had to find the field menu, ITEMS, the KEY ITEMS tab and USE by hand.
-- FIX: native 208 marks the request; once the press-A thread and its message are done (nothing busy), the bag opens
-- straight on the KEY ITEMS tab (FieldBag tab 5 = pockets 5 / 6) with the item the spot registered preselected
-- (Link23.gather: the method-4 rows next to Wes). A on an item USES it at once (FieldBag:use -> Link23 / Items51 ->
-- the registered room function); B closes the bag. A wrong item says "This can't be used here." and stays open.
-- RECONSTRUCTED: native 208's own code (start.dol) is not read - "after the thread, on KEY ITEMS, A uses" is the
-- behaviour the scripts imply (the line, then 208, then the thread ends; the item list it consults is native 17's).

local M = {}
M.ON = true
M.N = 208
M.KEY_TAB = 5
M.WAIT_S = 8          -- a request not served within this (a scene took over) is dropped
M.stats = { asked = 0, opened = 0, preselected = 0, used = 0, refused = 0, dropped = 0, cancelled = 0 }
M.last = nil

local function now() return love and love.timer and love.timer.getTime() or os.clock() end

-- the items the spots next to Wes registered (native 17 through their method-4 rows)
function M.wanted(f)
  local sc = f and f.scripts
  if not sc then return {} end
  pcall(function() require("src.colosseum.field.Link23").gather(f) end)
  local want = {}
  for id in pairs(sc.itemUse or {}) do want[id] = true end
  return want
end

local function ready(f)
  local sc = f.scripts
  local bag = f.bag
  if not (sc and bag) or bag.ui then return false end
  if f.battle then return false end
  if sc.cut and sc.cut.locked then return false end
  local th = sc.talk
  if th and th.state ~= "done" then return false end
  if f.events and (f.events.box or f.events.choiceBox or f.events.phase) then return false end
  if f.events and f.events.busy and f.events:busy() then return false end
  return true
end

-- open the bag on KEY ITEMS for the pending request (true when opened)
function M.serve(f)
  local p = f and f.ask208
  if not p then return false end
  if p.rec ~= f.rec or now() - p.t > M.WAIT_S then f.ask208 = nil; M.stats.dropped = M.stats.dropped + 1; return false end
  if not ready(f) then return false end
  f.ask208 = nil
  local want = M.wanted(f)
  f.bag.ui = { kind = "bag", tab = M.KEY_TAB, sel = 1, ask208 = true, want = want }
  M.stats.opened = M.stats.opened + 1
  local ids = {}; for id in pairs(want) do ids[#ids + 1] = id end
  table.sort(ids)
  M.last = { room = f.rec and (f.rec.archive or f.rec.name), want = ids }
  return true
end

function M.installBag()
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  if not (okB and type(B) == "table") or B._ask208 then return false end
  B._ask208 = true
  -- the preselection runs inside the list's own call (the + rows lent to KEY ITEMS are in it there)
  local oTab = B.tabItems
  function B:tabItems(k)
    local list = oTab(self, k)
    local u = self.ui
    if M.ON and u and u.kind == "bag" and u.ask208 and not u.picked and k == u.tab then
      u.picked = true
      for i, id in ipairs(list) do
        if u.want and u.want[id] then u.sel = i; M.stats.preselected = M.stats.preselected + 1; break end
      end
    end
    return list
  end
  local oKey = B.keypressed
  function B:keypressed(key)
    local u = self.ui
    if not (M.ON and u and u.kind == "bag" and u.ask208) then return oKey(self, key) end
    local r = oKey(self, key)
    local n = self.ui
    if n == nil then M.stats.cancelled = M.stats.cancelled + 1; return r end
    if n.kind == "bag" and n ~= u then n.ask208 = true; n.picked = true; n.want = u.want end -- (a module rebuilt the page)
    -- A on an item opened its action menu: use it here at once (the spot's own prompt, no USE / TOSS step)
    if n.kind == "action" and n.back == u and n.item then
      local id = n.item
      local ok, used = pcall(self.use, self, id)
      if ok and used then
        M.stats.used = M.stats.used + 1
        if self.ui == n then self.ui = nil end
      else
        M.stats.refused = M.stats.refused + 1
        local note = n.note or (u.note ~= nil and u.note) or "This can't be used here."
        if self.ui == n or self.ui == nil then self.ui = u end
        if self.ui == u then u.note = note end
      end
    end
    return r
  end
  return true
end

-- the room's natives table (FieldScripts:natives, through field/FixCore1) and the scripts' frame
function M.install(scripts, t)
  if not M.ON then return end
  M.installBag()
  local f = scripts and scripts.f
  if t then
    t[M.N] = function()
      if f then f.ask208 = { t = now(), rec = f.rec } end
      M.stats.asked = M.stats.asked + 1
      return 0
    end
    local okH, Nat = pcall(require, "src.colosseum.ScriptNatives")
    if okH and Nat and Nat.HANDLED then Nat.HANDLED[M.N] = true end
  end
  if scripts and not rawget(scripts, "_ask208") then
    rawset(scripts, "_ask208", true)
    local oUpdate = scripts.update
    scripts.update = function(self, ...)
      local r = oUpdate(self, ...)
      if self.f and self.f.ask208 then pcall(M.serve, self.f) end
      return r
    end
  end
end

return M
