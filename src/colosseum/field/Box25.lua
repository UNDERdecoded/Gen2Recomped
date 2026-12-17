-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- TREASURE BOXES AS THE GAME RUNS THEM (round 25).
-- From start.dol (FORMATS.md "Treasure boxes"; the table: Box25Import):
--   * THE FLOOR LOAD (0x80112FEC): every box row of the room becomes an
--     object (character file 0x377 / 0x378 / 0x379 by the model kind) at
--     its x / y / z and angle. TAKEN flag set -> 0x80116164 (obj, 0): a kind-1
--     box shows OPEN (clip 2, looping), kinds 2 / 3 are hidden; else (obj, 1):
--     clip 0 (shut). A NEEDED flag that is clear hides it, and only then is the
--     common script's function 10 attached (L3 = taken, L4 = needed): while
--     the box is not taken it shows it exactly while the needed flag is set.
--   * PRESS A (0x8012C0B4): the object in front of the player, when it is a
--     box (0x8018D7D0), gets 0x80116164 (obj, 2) = OPEN: nothing once taken;
--     a kind-1 box plays clip 1 once with sound 0x3C2 and waits for it, then
--     holds clip 2 (kinds 2 / 3 are hidden); the TAKEN flag is set; then
--     0x80115E6C gives the content by the row's give kind (sound 0x3CA):
--     1 = "found" line (common 15540 / 15545 by the quantity), the item into
--     the bag, "obtained" line (15544 / 15549; the PC lines 15546 / 15547 when
--     the bag is full); 4 = the same without the "found" line; 2 = money
--     ("found $" 15541, the money added, 15543); 3 = an e-file (15548, the
--     item, 15542; items 538..547 then show a line of their own with a
--     choice - not ported: logged). Message variables 0x2D = the item, 0x2F
--     = the quantity, 0x4B = the money.
-- RECONSTRUCTED: "in front of the player" = the port's talk reach
-- (FieldEvents.facingNpc), the box as an NPC-sized cylinder (its character
-- row's radius); the bag never fills in the port (no PC lines).

local Actor = require("src.colosseum.field.FieldActor")

local M = {}
M.SOUND = { OPEN = 0x3C2, GIVE = 0x3CA }
M.TEXT = { FOUND1 = 15540, FOUNDN = 15545, GOT1 = 15544, GOTN = 15549, MONEY_FOUND = 15541, MONEY_GOT = 15543,
  EFILE_FOUND = 15548, EFILE_GOT = 15542 }
M.CODE = { ITEM = 0x2D, QTY = 0x2F, MONEY = 0x4B }
M.CLIP = { SHUT = 1, OPENING = 2, OPEN = 3 } -- 1-based (the game's 0 / 1 / 2)
M.stats = { placed = 0, hidden = 0, opened = 0, given = 0, refused = 0, efileLines = 0 }

local docs = setmetatable({}, { __mode = "k" })
function M.load(cache)
  if not cache then return nil end
  if docs[cache] == nil then
    local ok, v = pcall(cache.loadLua, cache, require("src.colosseum.Box25Import").PATH)
    docs[cache] = ok and type(v) == "table" and v or false
  end
  return docs[cache] or nil
end

local function flags(f) return f.scripts and f.scripts.flags or f.flags end
local function test(f, id) local fl = flags(f); return fl and id and id > 0 and fl:test(id) or false end

-- the model record of a box kind: the character row naming that file id
local function modelFor(f, kind)
  local file = require("src.colosseum.Box25Import").MODEL_FILE[kind]
  if not file then return nil end
  for _, row in pairs(f.index and f.index.characters or {}) do
    if row.file == file and row.name then
      local rec = f:modelRec(row.name, "field_common")
      if rec then return rec, row end
    end
  end
  return nil
end

-- the clip a box shows now
local function pose(a, ci, hold)
  local c = Actor.clip(a.m, ci)
  a.clipIx, a.clip, a.role = ci, c, "box"
  a.frame = (hold and c) and math.max(0, c.frames - 1) or 0
end

-- shown? (the floor load + common function 10)
function M.visible(f, b)
  if test(f, b.row.taken) then return b.row.model == 1 end
  if b.row.need and b.row.need > 0 and not test(f, b.row.need) then return false end
  return true
end

local function boxUpdate(a, dt)
  local c = a.clip
  if not c then return end
  local len = math.max(1, c.frames)
  if a.boxMode == "opening" then
    a.frame = a.frame + dt * Actor.FPS
    if a.frame >= len - 1 then
      a.boxMode = "open"
      pose(a, M.CLIP.OPEN, false)
      local k = a.boxThen
      a.boxThen = nil
      if k then k() end
    end
  else
    a.frame = (a.frame + dt * Actor.FPS) % len
  end
end

-- the floor load: this room's boxes
function M.place(f)
  local doc = M.load(f and f.cache)
  local rid = f and f.rec and f.rec.field and f.rec.field.rid
  f.box25 = {}
  if not (doc and rid) then return 0 end
  for i, row in pairs(doc.boxes or {}) do
    if row.room == rid then
      local rec, crow = modelFor(f, row.model)
      local m = rec and Actor.model(f, rec)
      if m and m.mesh then
        local a = Actor.new(m, crow, row.x, row.y, row.z, row.angle or 0)
        a.box25, a.boxId = row, i
        a.row = nil -- (Actor.new puts the character row there; Field's NPCs use .row for their REL row number)
        a.update = boxUpdate
        if test(f, row.taken) then a.boxMode = "open"; pose(a, M.CLIP.OPEN, false)
        else a.boxMode = "shut"; pose(a, M.CLIP.SHUT, false) end
        f.box25[#f.box25 + 1] = { row = row, id = i, a = a }
        M.stats.placed = M.stats.placed + 1
      end
    end
  end
  return #f.box25
end

-- the shown boxes join the field's actors (drawn, walled, faced like NPCs)
function M.sync(f)
  local list = f.npcs
  if not (list and f.box25) then return end
  for _, b in ipairs(f.box25) do
    local want = M.visible(f, b)
    local at
    for k, n in ipairs(list) do if n == b.a then at = k; break end end
    if want and not at then list[#list + 1] = b.a
    elseif not want and at then table.remove(list, at); M.stats.hidden = M.stats.hidden + 1 end
  end
end

local function say(ev, id, codes, onClose)
  ev.msgCodes = codes
  if not ev:openText(id, nil, onClose) then if onClose then onClose() end end
end

-- 0x80115E6C: give the content
function M.give(f, row, done)
  local ev, shop = f.events, f.scripts and f.scripts.shop
  -- 0x3CA is a song row (the "got an item" jingle): played as music, the room's song resumes after the lines
  local Mu = require("src.colosseum.ColosseumMusic")
  local S14 = require("src.colosseum.field.FieldSound14")
  local room = S14.lastMusic
  pcall(Mu.request, M.SOUND.GIVE, 0, 127, f.cache)
  local inner = done
  done = function()
    if room then pcall(Mu.request, room, 0, 127, f.cache) end
    if inner then inner() end
  end
  local qty, item = row.qty or 0, row.item or 0
  local name = shop and shop:itemName(item) or ("ITEM %d"):format(item)
  M.stats.given = M.stats.given + 1
  if row.give == 1 or row.give == 4 then
    if qty <= 0 then return done and done() end
    local codes = { [M.CODE.ITEM] = name, [M.CODE.QTY] = tostring(qty) }
    local function got()
      if shop then shop:add(item, qty) end
      say(ev, qty == 1 and M.TEXT.GOT1 or M.TEXT.GOTN, { [M.CODE.ITEM] = name, [M.CODE.QTY] = tostring(qty) }, done)
    end
    if row.give == 1 then say(ev, qty == 1 and M.TEXT.FOUND1 or M.TEXT.FOUNDN, codes, got) else got() end
  elseif row.give == 2 then
    local codes = { [M.CODE.MONEY] = tostring(item) }
    say(ev, M.TEXT.MONEY_FOUND, codes, function()
      if shop and shop.st then shop.st.money = (shop.st.money or 0) + item; shop:save() end
      say(ev, M.TEXT.MONEY_GOT, { [M.CODE.MONEY] = tostring(item) }, done)
    end)
  elseif row.give == 3 then
    say(ev, M.TEXT.EFILE_FOUND, { [M.CODE.ITEM] = name }, function()
      if shop then shop:add(item, 1) end
      if item >= 538 and item <= 547 then M.stats.efileLines = M.stats.efileLines + 1 end
      say(ev, M.TEXT.EFILE_GOT, { [M.CODE.ITEM] = name }, done)
    end)
  elseif done then done() end
end

-- 0x80116164 (obj, 2): open a box
function M.open(f, b)
  local row, a = b.row, b.a
  if test(f, row.taken) then M.stats.refused = M.stats.refused + 1; return false end
  M.stats.opened = M.stats.opened + 1
  M.busy = true
  local function after()
    local fl = flags(f)
    if fl and row.taken and row.taken > 0 then fl:set(row.taken, 1) end
    if row.model ~= 1 then M.sync(f) end
    M.give(f, row, function() M.busy = false; local shop = f.scripts and f.scripts.shop; if shop then pcall(shop.save, shop) end end)
  end
  if row.model == 1 then
    pcall(require("src.colosseum.ColosseumAudio").play, M.SOUND.OPEN, f.cache)
    a.boxMode = "opening"
    pose(a, M.CLIP.OPENING, false)
    a.boxThen = after
  else
    -- kinds 2 / 3 vanish once taken (the flag is set first so sync hides them)
    local fl = flags(f)
    if fl and row.taken and row.taken > 0 then fl:set(row.taken, 1) end
    M.sync(f)
    after()
  end
  return true
end

-- the box in front of Wes: 0x8018CD08 (0, ?, 1.2, 40): reach 10 x 1.2 beyond the
-- player's radius (+ the box's own), within 40 degrees of his facing; the nearest
M.REACH, M.ANGLE = 12, 40
function M.facing(f)
  local p = f.player
  if not p then return nil end
  local best, bd
  for _, b in ipairs(f.box25 or {}) do
    local a = b.a
    local dx, dz = a.x - p.x, a.z - p.z
    local d = math.sqrt(dx * dx + dz * dz)
    if d <= (p.radius or 4) + (a.radius or 3) + M.REACH and math.abs(a.y - p.y) < 12 and M.visible(f, b) then
      local bearing = math.deg(math.atan2(dx, dz))
      local diff = ((bearing - p.facing + 180) % 360) - 180
      if math.abs(diff) <= M.ANGLE and (not bd or d < bd) then best, bd = b, d end
    end
  end
  return best
end

-- the scripts' natives table is rebuilt at each room load (FieldScripts:natives): the floor load
function M.install(scripts)
  local f = scripts and scripts.f
  if not f or not M.load(f.cache) then return end
  M.busy = false
  pcall(M.place, f)
  if not f._box25 then
    f._box25 = true
    local origPlace = f.placeNpcs
    f.placeNpcs = function(self, ...)
      local r = origPlace(self, ...)
      pcall(M.sync, self)
      return r
    end
    local origUpdate = f.update
    f.update = function(self, dt, ...)
      local r = origUpdate(self, dt, ...)
      if not self.battle then pcall(M.sync, self) end
      return r
    end
  end
  local E = require("src.colosseum.field.FieldEvents")
  if not E._box25 then
    E._box25 = true
    local origA = E.pressA
    E.pressA = function(self, ...)
      if not (self.phase or self.box or M.busy) then
        local cut = self.f.scripts and self.f.scripts.cut
        if not (cut and cut.locked) then
          local b = M.facing(self.f)
          if b and M.open(self.f, b) then return true end
        end
      end
      return origA(self, ...)
    end
    local origBusy = E.busy
    E.busy = function(self, ...) return M.busy or origBusy(self, ...) end
  end
end

function M.hudLine(f)
  local s = M.stats
  return ("boxes25 here %d placed %d opened %d given %d refused %d"):format(f and f.box25 and #f.box25 or 0, s.placed, s.opened, s.given, s.refused)
end

pcall(function() local O = require("src.colosseum.models.BoxOpen11"); O.install(M); local inst = M.install; M.install = function(sc) O.install(M); return inst(sc) end end) -- models r11: chests open at 0.5 a tick to the clip's end (0x8018B76C / 0x8018B07C); + crates open before their trigger's script

return M
