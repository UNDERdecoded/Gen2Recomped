-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ZELDA RANDOMIZER: STORY ITEMS in A Link to the Past (round 104; OURS).
-- The placement and its logic: StoryLogic.lua.  The setting:
-- progress.rando103.story = { on, seed, got } (ZeldaRando.lua; new files
-- only).  OFF: every wrapper below calls the original with the same
-- arguments and nothing else.
--
-- THE SEAMS (installed from Game.lua after DropRando103, so they sit outside
-- every other wrapper; no edit in the shared files):
--   G:escapeAct      a chest Link opens: its item (Interior.markChests' k-th
--                    chest of the room = location "cRRR_k") is set to the
--                    placed one, resolved now (progressive glove / mail /
--                    boomerang), before Lamp95 / the receipt run -- so the
--                    rising item, its menu icon and kReceiveItemMsgs' text are
--                    the item Link gets.  The castle's passage / cell lamp
--                    chests still give the lamp when Link has none.
--   G:getItem        a person's gift (StoryRando.NPC: the cartridge's receipt
--                    id + the module that gives it, read off the call stack):
--                    swapped for the placed item, once per location
--                    (progress.rando103.story.got).
--   G:receiptMessage the swapped gift's text box shows the item Link got.
--   G:drawItemIcon   King Zora's / the catfish's thrown item and the library
--                    book on its shelf are drawn as the placed item.
-- THE CHECKS THAT EXPECTED THEIR OWN ITEM (each faked only during its call,
-- "has the item" = "this location was collected"):
--   Sahasrahla (Npc.talk, boots byte 0x39; his gift also wrote the boots byte
--   directly -- undone unless Link really has boots), the old man (OldMan.prep:
--   gone once Link has the mirror), the library book (DashItem.update), the
--   sick kid (Townsfolk30.prep: the net), the catfish (Catfish79.update: Quake),
--   the tablets (G:escapeOwFrame in the Light World: Ether / Bombos).
local Z = require("src.zelda.ZeldaRando")
local L = require("src.zelda.alttp.StoryLogic")

local S = {}

-- a person's gift: receipt id -> location + the module (file) that gives it
S.NPC = {
  [0x4B] = { key = "npc:sasha", src = "Npc" },
  [0x1A] = { key = "npc:oldman", src = "OldMan" },
  [0x1D] = { key = "npc:library", src = "DashItem" },
  [0x1E] = { key = "npc:zora", src = "Zora52" },
  [0x11] = { key = "npc:catfish", src = "Zora52" },
  [0x21] = { key = "npc:sickkid", src = "Townsfolk30" },
  [0x16] = { key = "npc:merchant", src = "Bottle67" },
  [0x10] = { key = "npc:ether", src = "OwEvents" },
  [0x0F] = { key = "npc:bombos", src = "OwEvents" },
}
-- gifts whose own code shows no receipt text (we show it)
S.SAY = { ["npc:library"] = true, ["npc:ether"] = true, ["npc:bombos"] = true }
-- items drawn before they are taken (drawItemIcon)
S.ICON = { [0x1E] = "npc:zora", [0x11] = "npc:catfish", [0x1D] = "npc:library" }
S.LAMP_CHESTS = { c055_1 = true, c080_1 = true }

-- ------------------------------------------------------------------ state
-- the active story state { plan, got, st } or nil (off / no file / no plan)
function S.active(game)
  if type(game) ~= "table" then return nil end
  local st = Z.story(game)
  if not (st and st.on and st.seed) then return nil end
  local c = game.storyCache
  if c and c.st == st and c.seed == st.seed then return c end
  local plan = game.storyPlan
  if not plan or game.storyPlanSeed ~= st.seed then
    plan = L.plan(st.seed)
    game.storyPlan, game.storyPlanSeed = plan, st.seed
  end
  if not plan then return nil end
  st.got = type(st.got) == "table" and st.got or {}
  c = { plan = plan, got = st.got, st = st, seed = st.seed }
  game.storyCache = c
  return c
end

local function gear(game) return game.data and game.data.t and game.data.t.gear end
local function invOf(game) return require("src.zelda.alttp.Menu").inventory(game) end
-- does Link own receipt id's item (its inventory byte is not 0)
function S.owns(game, id)
  local g = gear(game)
  local addr = g and g.addr and g.addr[id + 1]
  if not addr then
    for _, v in ipairs((game.progress and game.progress.items) or {}) do if v == id then return true end end
    return false
  end
  return (invOf(game)[addr] or 0) ~= 0
end

-- the receipt id a placed item gives now
function S.resolve(game, it)
  if type(it) == "number" then return it end
  if it == "glove" then return S.owns(game, 0x1B) and 0x1C or 0x1B end
  if it == "mail" then return S.owns(game, 0x22) and 0x23 or 0x22 end
  if it == "boom" then return S.owns(game, 0x0C) and 0x2A or 0x0C end
  if it == "alt0C" or it == "alt12" then
    local t = game.data and game.data.t and game.data.t.lamp95
    local a = t and t.alt and t.alt[(it == "alt0C" and 0x0C or 0x12) + 1]
    return (a and a ~= 0xFF) and a or 0x36
  end
  return L.ID_OF[it] or 0x36
end

-- the module file names on the call stack (the first one S.NPC knows)
local SRCS = {}
for _, n in pairs(S.NPC) do SRCS[n.src] = true end
function S.callerSrc()
  for lvl = 3, 14 do
    local info = debug.getinfo(lvl, "S")
    if not info then break end
    local name = (info.source or ""):match("([%w_]+)%.lua$")
    if name and SRCS[name] then return name end
  end
  return nil
end

-- ------------------------------------------------------------------ faking "has the item"
-- during fn: Link has receipt id `id` exactly when `want` (progress.items and
-- its inventory byte); afterwards everything as it was, plus whatever the call
-- itself gave
function S.withHas(game, id, want, fn, ...)
  local p = game.progress
  local g = gear(game)
  local addr = g and g.addr and g.addr[id + 1]
  local val = g and g.value and g.value[id + 1]
  local items0 = p.items
  local items = {}
  for _, v in ipairs(items0 or {}) do if v ~= id then items[#items + 1] = v end end
  if want then items[#items + 1] = id end
  local n = #items
  p.items = items
  local inv, sNum, sStr, fakeVal
  if addr then
    p.inv = p.inv or {}
    inv = p.inv
    sNum, sStr = inv[addr], inv[tostring(addr)]
    inv[tostring(addr)] = nil
    fakeVal = want and ((val and val > 0) and val or 1) or nil
    inv[addr] = fakeVal
  end
  local res = { pcall(fn, ...) }
  -- restore: the old list plus what the call added
  local now = p.items
  local back = {}
  for _, v in ipairs(items0 or {}) do back[#back + 1] = v end
  if now == items then for i = n + 1, #now do back[#back + 1] = now[i] end end
  if items0 ~= nil or #back > 0 then p.items = back else p.items = nil end
  if inv and p.inv == inv then
    if inv[addr] == fakeVal and inv[tostring(addr)] == nil then inv[addr], inv[tostring(addr)] = sNum, sStr end
  end
  if not res[1] then error(res[2], 0) end
  return unpack(res, 2)
end

local function got(game, key)
  local c = S.active(game)
  return c and c.got[key] ~= nil
end

-- ------------------------------------------------------------------ install
function S.install(G)
  if G.storyRandoInstalled then return end
  G.storyRandoInstalled = true

  -- chests
  local act0 = G.escapeAct
  function G:escapeAct()
    local c = S.active(self)
    local inside = self.interior
    if not (c and inside and inside.chestAt and inside.chests) then return act0(self) end
    local E = require("src.zelda.alttp.Escape")
    local lk = self.link
    local f = E.FRONT and E.FRONT[lk.facing]
    local chest = f and inside:chestAt(lk.x + f[1], lk.y + f[2])
    if not chest or chest.opened or chest.lock then return act0(self) end
    local k = 0
    for _, ch in ipairs(inside.chests) do
      if not ch.lock then k = k + 1 end
      if ch == chest then break end
    end
    local key = string.format("c%03X_%d", inside.room or 0, k)
    local placed = c.plan[key]
    if placed == nil then return act0(self) end
    local item
    if S.LAMP_CHESTS[key] and not S.owns(self, 0x12) then item = 0x12   -- the cartridge's lamp fallback
    else item = S.resolve(self, placed) end
    local saved = chest.item
    chest.item = item
    self.storyChestAct = true
    local ok, r = pcall(act0, self)
    self.storyChestAct = nil
    if chest.opened then
      c.got[key] = item
      self.storyLog = self.storyLog or {}
      self.storyLog[#self.storyLog + 1] = { key = key, placed = placed, item = item }
    else
      chest.item = saved
    end
    if not ok then error(r, 0) end
    return r
  end

  -- people's gifts
  local get0 = G.getItem
  function G:getItem(id)
    local c = S.active(self)
    if not c then return get0(self, id) end
    self.storyXlat = nil
    local n = (not self.storyChestAct) and S.NPC[id]
    if n and c.got[n.key] == nil and c.plan[n.key] ~= nil and S.callerSrc() == n.src then
      local real = S.resolve(self, c.plan[n.key])
      c.got[n.key] = real
      self.storyXlat = { from = id, to = real, key = n.key }
      self.storyLog = self.storyLog or {}
      self.storyLog[#self.storyLog + 1] = { key = n.key, placed = c.plan[n.key], item = real }
      if n.key == "npc:sasha" then
        -- Sasha's gift wrote the boots byte itself before its receipt: only real boots keep it
        local p = self.progress
        p.inv = p.inv or {}
        p.inv[0x39], p.inv["57"] = c.st.boots and 1 or nil, nil
      end
      local r = get0(self, real)
      if real == 0x4B then c.st.boots = true end
      if S.SAY[n.key] and not self.textBox then
        local rm = self:receiptMessage(id)
        if rm then self:showMessage(rm) end
      end
      return r
    end
    local r = get0(self, id)
    if id == 0x4B then c.st.boots = true end
    return r
  end

  local rm0 = G.receiptMessage
  function G:receiptMessage(item)
    local x = self.storyXlat
    if x and item == x.from and S.active(self) then item = x.to end
    return rm0(self, item)
  end

  local icon0 = G.drawItemIcon
  if icon0 then
    function G:drawItemIcon(item, x, y)
      local key = S.ICON[item]
      local c = key and S.active(self)
      if c and c.got[key] == nil and c.plan[key] ~= nil then
        item = S.resolve(self, c.plan[key])
        -- the red boomerang has no receipt icon entry: the boomerang's menu slot, its second picture
        local RS = require("src.zelda.alttp.Menu").RECEIPT_SLOT
        if item == 0x2A and RS and not RS[0x2A] and RS[0x0C] then
          RS[0x2A] = { RS[0x0C][1], 2 }
          local ok, err = pcall(icon0, self, item, x, y)
          RS[0x2A] = nil
          if not ok then error(err, 0) end
          return
        end
      end
      return icon0(self, item, x, y)
    end
  end

  -- the checks
  local Npc = require("src.zelda.alttp.Npc")
  local talk0 = Npc.talk
  Npc.talk = function(game, a, ...)
    if a and a.type == 0x16 and S.active(game) then
      return S.withHas(game, 0x4B, got(game, "npc:sasha"), talk0, game, a, ...)
    end
    return talk0(game, a, ...)
  end

  local OM = require("src.zelda.alttp.OldMan")
  local prep0 = OM.prep
  OM.prep = function(self, a, ...)
    local game = self.game
    if S.active(game) then return S.withHas(game, 0x1A, got(game, "npc:oldman"), prep0, self, a, ...) end
    return prep0(self, a, ...)
  end

  local DI = require("src.zelda.alttp.DashItem")
  local dup0 = DI.update
  DI.update = function(actors, a, ...)
    local game = actors.game
    if not a.dashPrep and S.active(game) then
      return S.withHas(game, 0x1D, got(game, "npc:library"), dup0, actors, a, ...)
    end
    return dup0(actors, a, ...)
  end

  local TF = require("src.zelda.alttp.Townsfolk30")
  local tprep0 = TF.prep
  TF.prep = function(actors, a, ...)
    local game = actors.game
    if a and a.type == 0x1F and S.active(game) then
      return S.withHas(game, 0x21, got(game, "npc:sickkid"), tprep0, actors, a, ...)
    end
    return tprep0(actors, a, ...)
  end

  local CF = require("src.zelda.alttp.Catfish79")
  local cup0 = CF.update
  CF.update = function(self, a, ...)
    local game = self.game
    if S.active(game) then return S.withHas(game, 0x11, got(game, "npc:catfish"), cup0, self, a, ...) end
    return cup0(self, a, ...)
  end

  -- the tablets: only on the frame Link reads one (OwEvents' tabletFrame test:
  -- facing up in front of it, A or Y), so the medallions work as usual otherwise
  local ow0 = G.escapeOwFrame
  function G:escapeOwFrame(inp)
    if inp and (inp.a or inp.y) and S.atTablet(self) and S.active(self) then
      return S.withHas(self, 0x10, got(self, "npc:ether"), S.withHas, self, 0x0F, got(self, "npc:bombos"), ow0, self, inp)
    end
    return ow0(self, inp)
  end

  -- Sahasrahla's boots test also moves a byte-0x35 item (the cape) into the
  -- boots byte when the boots byte is empty (an old save repair, Npc.lua); a
  -- shuffled cape can come first, so the cape byte is kept out of his talk
  local talk1 = Npc.talk
  Npc.talk = function(game, a, ...)
    if not (a and a.type == 0x16 and S.active(game)) then return talk1(game, a, ...) end
    local p = game.progress
    p.inv = p.inv or {}
    local inv = p.inv
    local c1, c2 = inv[0x35], inv["53"]
    inv[0x35], inv["53"] = nil, nil
    local res = { pcall(talk1, game, a, ...) }
    if p.inv == inv then inv[0x35], inv["53"] = c1, c2 end
    if not res[1] then error(res[2], 0) end
    return unpack(res, 2)
  end
end

-- Link reading a tablet this frame (the test of OwEvents' tabletFrame)
function S.atTablet(game)
  local lk = game.link
  if not (lk and lk.world == "lw" and lk.facing == 0 and game.area) then return false end
  local list = game.tabletList
  if game.tabletKey ~= game.area.parent then
    -- OwEvents' list for this area is not built yet: the same walk (its npc table, the tablet type)
    list = {}
    local t = game.data and game.data.t and game.data.t.npc
    local prog = game.storyProgress and game:storyProgress() or 1
    local phase = (prog == 2 and 2) or (prog == 3 and 3) or 1
    local parent = game.area.parent
    local l = t and t.ow and t.ow[phase] and t.ow[phase][parent + 1]
    local bx, by = (parent % 8) * 512, math.floor((parent % 64) / 8) * 512
    local TAB = require("src.zelda.alttp.OwEvents").TABLET
    for _, e in ipairs(l or {}) do
      if e[3] == TAB then list[#list + 1] = { x = bx + e[2] * 16, y = by + e[1] * 16 } end
    end
  end
  for _, tb in ipairs(list or {}) do
    if math.abs(lk.x - tb.x) < 16 and lk.y >= tb.y + 8 and lk.y <= tb.y + 24 then return true end
  end
  return false
end

return S
