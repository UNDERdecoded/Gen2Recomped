-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8 (user feedback 2026-12-16): HMs ARE ITEMS. HM01..HM08 (the section-16 order: ROCK
-- SMASH, STRENGTH, FLASH, SURF, ROCK CLIMB, DEFOG, DIVE, FLY) sit in the bag's TMs pocket (the game's own
-- bag window and list), named "HM0n <MOVE>", reusable and never consumed. Each is the reward of its HM main
-- quest (p.giveHm: + flag hm.has_<id>). USE on a party POKeMON teaches the move (the compatibility of
-- D-G2, the forget flow with the HM lock: hm/HmTeach). They cannot be thrown away.
--
-- The HMs live in the + state, not in the port's bag table: while the bag is open they are lent to the
-- bag list (ids M.BASE + n, outside the disc's item rows) and taken out again after every key and draw,
-- so the slot's bag data never holds them. Wrapped from here over field/FieldBag + FieldShop (no shared edit);
-- outside a + run nothing changes.

local M = {}
M.BASE = 0x7E00
M.TM_POCKET = 4
M.stats = { lent = 0, used = 0, refusedToss = 0 }

local function session()
  local ok, Boot = pcall(require, "src.colosseum.plus.PlusBoot")
  return ok and Boot.active or nil
end

-- pure: HM number (1..8) of an item id, or nil
function M.number(id) if type(id) == "number" and id > M.BASE and id <= M.BASE + 8 then return id - M.BASE end return nil end
function M.idOf(n) return M.BASE + n end

-- the HM def of number n (hms in badge order = HM01..HM08)
local function defOf(s, n)
  local list = s and s.watcher.content.hms or {}
  return list[n]
end

-- pure: "HM04 SURF"
function M.name(n, title) return ("HM%02d %s"):format(n, title or "?") end

local function titleOf(s, h)
  local ok, HO = pcall(require, "src.colosseum.plus.hm.HmObstacles")
  return ok and HO.hmTitleOf(s.watcher.content, h) or h.id:upper()
end

-- lend the owned HMs to the bag table for one call; returns the ids lent
local function lend(self, s)
  local shop = self.shop and self:shop()
  if not (shop and shop.st and shop.st.bag and s) then return nil end
  local Core = require("src.colosseum.plus.hm.HmCore")
  local lent = {}
  for n, h in ipairs(s.watcher.content.hms or {}) do
    if n <= 8 and Core.hasHm(s.store, h.id) then
      local id = M.idOf(n)
      if shop.st.bag[id] == nil then shop.st.bag[id] = 1; lent[#lent + 1] = id end
    end
  end
  M.stats.lent = M.stats.lent + #lent
  return lent, shop
end
local function unlend(lent, shop) for _, id in ipairs(lent or {}) do shop.st.bag[id] = nil end end

function M.install()
  if M.installed then return true end
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  local okS, S = pcall(require, "src.colosseum.field.FieldShop")
  if not (okB and okS and type(B) == "table" and type(S) == "table") then return false end
  M.installed = true
  local oItem, oUse, oUseOn, oKey, oDraw, oText = B.item, B.use, B.useOn, B.keypressed, B.draw, B.pocketText
  local oName = S.itemName

  function B:item(id)
    local n = M.number(id)
    if n and session() then return { b = M.TM_POCKET, d = "plushm" .. n, v = 0, plusHm = n } end
    return oItem(self, id)
  end
  function B:pocketText(id, fallback)
    if type(id) == "string" and id:match("^plushm%d$") then
      local s = session()
      local h = defOf(s, tonumber(id:sub(7)))
      if s and h then return ("Teaches %s to a POKeMON. An HM never wears out: use it as often as you like."):format(titleOf(s, h)) end
    end
    return oText(self, id, fallback)
  end
  function S:itemName(id)
    local n = M.number(id)
    local s = n and session()
    local h = s and defOf(s, n)
    if h then return M.name(n, titleOf(s, h)) end
    return oName(self, id)
  end
  -- USE: pick the POKeMON (the game's party list), then the teach flow
  function B:use(id)
    if M.number(id) and session() then
      self.ui = { kind = "party", sel = 1, use = id, back = self.ui and self.ui.back or self.ui }
      return true
    end
    return oUse(self, id)
  end
  function B:useOn(id, i)
    local n = M.number(id)
    local s = n and session()
    if not s then return oUseOn(self, id, i) end
    local h = defOf(s, n)
    self:close()
    M.stats.used = M.stats.used + 1
    if h then s.runner:start("hm.item_teach", { interactive = true, fn = function(p) p.teachHm(h.id, i) end }) end
    return true
  end
  function B:keypressed(key)
    local s = session()
    if not (s and self.ui) then return oKey(self, key) end
    local u = self.ui
    -- an HM can't be thrown away (the action window's second row)
    if u.kind == "action" and M.number(u.item) and u.sel == 2 and (key == "return" or key == "space" or key == "z" or key == "kpenter") then
      M.stats.refusedToss = M.stats.refusedToss + 1
      self.ui = u.back
      self.ui.note = "An HM can't be thrown away."
      return true
    end
    local lent, shop = lend(self, s)
    local ok, r = pcall(oKey, self, key)
    if lent then unlend(lent, shop) end
    if not ok then error(r, 0) end
    return r
  end
  function B:draw(L)
    local s = session()
    if not (s and self.ui) then return oDraw(self, L) end
    local lent, shop = lend(self, s)
    local ok, r = pcall(oDraw, self, L)
    if lent then unlend(lent, shop) end
    if not ok then error(r, 0) end
    return r
  end
  return true
end

return M
