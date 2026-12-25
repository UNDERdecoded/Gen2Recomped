-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD'S TREASURES (round 21 XD-STORY; installed by Xd6Field `-- xd20`). The table is
-- Xd21StoryImport's (common_rel, Colosseum's box rows byte for byte); the code is start.dol's,
-- the same steps as Colosseum's (field/Box25) at XD's addresses (FORMATS "Round 21 (XD-STORY)"):
--   * THE FLOOR LOAD (0x8011F838): every row of the room (+0x04 = 38.16's floor id) becomes an
--     object of the model kind (1 the chest `t_box_00` file 0x2F8, 2 the sparkle `kirari` 0x2F9,
--     3 file 0x2FA) at x / y / z and the angle. TAKEN set -> 0x80121934(obj, 0): a chest holds
--     clip 2 (open, looping), kinds 2 / 3 are hidden; else (obj, 1): clip 0 (shut). A NEEDED
--     flag that is clear hides it and attaches the common script's function 11 (taken, needed).
--   * OPEN (0x80121934 mode 2): nothing once taken; a chest plays clip 1 once with sound 0x461
--     and waits for it; then mode 0 (chest open / the rest hidden); the TAKEN flag is set
--     (0x801A0340); then 0x80121668 gives the content by the give kind:
--       1 an item: sound 0x3CE; codes 0x2D the item, 0x2F the count; "found" 54002 (one) /
--         54003 (more); into the bag (0x8014CAE8); "obtained" 54005 / 54006 (the PC lines
--         54007 / 54008 / 54009 when the bag is full - the port's bag never is);
--       4 the same without the "found" line (43.26 uses this kind);
--       2 money: code 0x4B, 54001, the money added (0x8014C8C0), 54004;
--       3 nothing.
-- RECONSTRUCTED: "in front of the player" = Colosseum's reach (0x8018CD08's 1.2 x 10 beyond
-- the radii, 40 degrees; XD's own reach not read); the jingle 0x3CE then the floor song again.

local M = {}
M.MODEL_FILE = { [1] = 0x2F8, [2] = 0x2F9, [3] = 0x2FA }
M.SOUND = { OPEN = 0x461, GIVE = 0x3CE }
M.TEXT = { MONEY_FOUND = 54001, FOUND1 = 54002, FOUNDN = 54003, MONEY_GOT = 54004, GOT1 = 54005, GOTN = 54006 }
M.CODE = { ITEM = 0x2D, QTY = 0x2F, MONEY = 0x4B }
M.CLIP = { SHUT = 1, OPENING = 2, OPEN = 3 } -- 1-based (the game's 0 / 1 / 2)
M.REACH, M.ANGLE = 12, 40
M.stats = { placed = 0, opened = 0, given = 0, refused = 0, noModel = 0 }

local St = function() return require("src.xd.XdState") end

local docs = setmetatable({}, { __mode = "k" })
function M.load(cache)
  if not cache then return nil end
  if docs[cache] == nil then docs[cache] = require("src.xd.Xd21StoryImport").load(cache) or false end
  return docs[cache] or nil
end

local function taken(s, row) return row.taken and row.taken > 0 and St().known(s.state, row.taken) or false end

-- (pure) shown? (the floor load + common function 11): taken -> only an open chest; a NEEDED
-- flag that is clear hides it
function M.visible(known, row)
  if row.taken and row.taken > 0 and known(row.taken) then return row.model == 1 end
  if row.need and row.need > 0 and not known(row.need) then return false end
  return true
end

-- (pure) this floor's rows, in table order
function M.rowsFor(doc, rid)
  local out = {}
  if not (doc and doc.boxes and rid) then return out end
  local n = doc.count or 0
  for i = 0, math.max(n - 1, 0) do
    local r = doc.boxes[i]
    if r and r.room == rid and (r.model or 0) > 0 then out[#out + 1] = { id = i, row = r } end
  end
  return out
end

-- (pure) the box in front of a player { x, z, facing, radius } among { a = { x, y, z, radius }, shown }
function M.pick(p, list)
  local best, bd
  for _, b in ipairs(list or {}) do
    local a = b.a
    if a and b.shown then
      local dx, dz = a.x - p.x, a.z - p.z
      local d = math.sqrt(dx * dx + dz * dz)
      if d <= (p.radius or 4) + (a.radius or 3) + M.REACH and math.abs((a.y or 0) - (p.y or 0)) < 12 then
        local bearing = math.deg(math.atan2(dx, dz))
        local diff = ((bearing - (p.facing or 0) + 180) % 360) - 180
        if math.abs(diff) <= M.ANGLE and (not bd or d < bd) then best, bd = b, d end
      end
    end
  end
  return best
end

local function modelFor(f, kind)
  local file = M.MODEL_FILE[kind]
  if not (file and f.modelRec) then return nil end
  for _, row in pairs(f.index and f.index.characters or {}) do
    if type(row) == "table" and row.file == file and row.name then
      local rec = f:modelRec(row.name, "field_common") or f:modelRec(row.name)
      if rec then return rec, row end
    end
  end
  return nil
end

local function pose(a, ci)
  local Actor = require("src.colosseum.field.FieldActor")
  local c = Actor.clip(a.m, ci)
  a.clipIx, a.clip, a.role = ci, c, "box"
  a.frame = 0
end

local function boxUpdate(a, dt)
  local Actor = require("src.colosseum.field.FieldActor")
  local c = a.clip
  if not c then local k = a.boxThen; a.boxThen = nil; if k then k() end; return end
  local len = math.max(1, c.frames)
  if a.boxMode == "opening" then
    a.frame = a.frame + dt * Actor.FPS
    if a.frame >= len - 1 then
      a.boxMode = "open"
      pose(a, M.CLIP.OPEN)
      local k = a.boxThen
      a.boxThen = nil
      if k then k() end
    end
  else
    a.frame = (a.frame + dt * Actor.FPS) % len
  end
end

-- the floor load: this room's treasures (s = XdFieldScripts)
function M.place(s)
  local f = s.f
  local rid = s.rec and s.rec.field and s.rec.field.rid
  f.box21 = {}
  local doc = M.load(f.cache)
  if not (doc and rid) then return 0 end
  local Actor = require("src.colosseum.field.FieldActor")
  for _, e in ipairs(M.rowsFor(doc, rid)) do
    local row = e.row
    local rec, crow = modelFor(f, row.model)
    local ok, m = pcall(Actor.model, f, rec)
    local a
    if rec and ok and m and m.mesh then
      a = Actor.new(m, crow, row.x, row.y, row.z, row.angle or 0)
      a.row = nil
      a.update = boxUpdate
      if taken(s, row) then a.boxMode = "open"; pose(a, M.CLIP.OPEN) else a.boxMode = "shut"; pose(a, M.CLIP.SHUT) end
    else
      -- no model: an invisible stand-in still answers A (the content is the disc's)
      M.stats.noModel = M.stats.noModel + 1
      a = { x = row.x, y = row.y, z = row.z, radius = 3, ghost21 = true }
    end
    a.box21 = row
    f.box21[#f.box21 + 1] = { row = row, id = e.id, a = a }
    M.stats.placed = M.stats.placed + 1
  end
  M.sync(s)
  if #f.box21 > 0 then s:log(("xd21 treasures: %d on floor %d"):format(#f.box21, rid)) end
  return #f.box21
end

-- the shown ones join the field's actors (drawn, walled, faced like NPCs)
function M.sync(s)
  local f = s.f
  local list = f.npcs
  if not (list and f.box21) then return end
  local function known(id) return St().known(s.state, id) end
  for _, b in ipairs(f.box21) do
    b.shown = M.visible(known, b.row)
    if not b.a.ghost21 then
      local at
      for k, n in ipairs(list) do if n == b.a then at = k; break end end
      if b.shown and not at then list[#list + 1] = b.a
      elseif not b.shown and at then table.remove(list, at) end
    end
  end
end

local function say(s, id, codes, onClose)
  local ev = s.f.events
  if not ev then if onClose then onClose() end; return end
  ev.msgCodes = codes
  if not ev:openText(id, nil, onClose) then if onClose then onClose() end end
end

-- 0x80121668: give the content (kind, content, count); done() after the last line
function M.give(s, kind, item, qty, done)
  local f = s.f
  local shop = s.shop or require("src.xd.Xd6Field").shop(s)
  pcall(require("src.xd.Xd19Audio").play, f.cache, M.SOUND.GIVE)
  local inner = done
  done = function()
    pcall(require("src.xd.Xd6Field").floorSong, s, s.rec)
    if inner then inner() end
  end
  qty = qty or 0
  M.stats.given = M.stats.given + 1
  if kind == 1 or kind == 4 then
    if qty <= 0 then return done() end
    local name = shop:itemName(item)
    local codes = { [M.CODE.ITEM] = name, [M.CODE.QTY] = tostring(qty) }
    local function got()
      shop:add(item, qty)
      say(s, qty == 1 and M.TEXT.GOT1 or M.TEXT.GOTN, { [M.CODE.ITEM] = name, [M.CODE.QTY] = tostring(qty) }, done)
    end
    if kind == 1 then say(s, qty == 1 and M.TEXT.FOUND1 or M.TEXT.FOUNDN, codes, got) else got() end
  elseif kind == 2 then
    say(s, M.TEXT.MONEY_FOUND, { [M.CODE.MONEY] = tostring(item) }, function()
      s.state.money = (s.state.money or 0) + item
      s.state.dirty = true
      say(s, M.TEXT.MONEY_GOT, { [M.CODE.MONEY] = tostring(item) }, done)
    end)
  else
    done()
  end
end

-- 0x80121934 mode 2: open
function M.open(s, b)
  local row, a = b.row, b.a
  if taken(s, row) then M.stats.refused = M.stats.refused + 1; return false end
  M.stats.opened = M.stats.opened + 1
  M.busy = true
  s:log(("xd21 treasure %d opened: item %d x%d (flag %d)"):format(b.id, row.item or 0, row.qty or 0, row.taken or 0))
  local function after()
    if row.taken and row.taken > 0 then St().setVal(s.state, row.taken, 1) end
    M.sync(s)
    M.give(s, row.give, row.item, row.qty, function()
      M.busy = false
      pcall(St().save, s.state)
    end)
  end
  if row.model == 1 and not a.ghost21 then
    pcall(require("src.xd.Xd19Audio").play, s.f.cache, M.SOUND.OPEN)
    a.boxMode = "opening"
    pose(a, M.CLIP.OPENING)
    a.boxThen = after
  else
    after()
  end
  return true
end

function M.facing(s)
  local f = s.f
  local p = f and f.player
  if not (p and f.box21) then return nil end
  return M.pick(p, f.box21)
end

function M.install(XS)
  if XS._xd21box then return end
  XS._xd21box = true
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec)
    local r = oLoad(s, rec)
    M.busy = false
    pcall(M.place, s)
    return r
  end
  -- the treasure's lines hold the floor's script threads (RECONSTRUCTED from 0x80121668's
  -- 0x80125E00 (0x80, ...) at the give's start: the field's event mode): a room loop that
  -- watches the TAKEN flag (M1_houseB_1F's ev_get_cd) runs once the lines are over
  local oUpd = XS.update
  XS.update = function(s, dt, ...)
    -- xd37s: Field:placeNpcs builds a NEW actor list (after the floor load and whenever the scripts' rows change),
    -- which dropped the shown treasures (D5_factory_1F's chests: shown, never drawn); re-join them to each new list
    if s.f and s.f.box21 and s.f.npcs and s.f._box21List ~= s.f.npcs then s.f._box21List = s.f.npcs; pcall(M.sync, s) end
    if M.busy and s.f and s.f.box21 then
      local ev = s.f.events
      M.idle = (ev and (ev.box or ev.phase)) and 0 or ((M.idle or 0) + (dt or 0))
      if M.idle > 3 then M.busy = false; s:log("xd21 treasure: the give's lines ended without their callback (released)") end
      return
    end
    return oUpd(s, dt, ...)
  end
  local E = require("src.colosseum.field.FieldEvents")
  if not E._xd21box then
    E._xd21box = true
    local origA = E.pressA
    E.pressA = function(self, ...)
      local s = self.f and self.f.scripts
      if s and self.f.box21 and not (self.phase or self.box or M.busy) and s.state then
        local cut = s.cut
        if not (cut and cut.locked) and not (s.busy and s:busy()) then
          local b = M.facing(s)
          -- the nearest object in front answers A (treasures and characters are both field objects)
          local n = b and self.facingNpc and self:facingNpc()
          local p = self.f.player
          if n and p and n ~= b.a then
            local dn = (n.x - p.x) ^ 2 + (n.z - p.z) ^ 2
            local db = (b.a.x - p.x) ^ 2 + (b.a.z - p.z) ^ 2
            if dn < db then b = nil end
          end
          if b and M.open(s, b) then return true end
        end
      end
      return origA(self, ...)
    end
    local origBusy = E.busy
    E.busy = function(self, ...) return (self.f and self.f.box21 and M.busy) or origBusy(self, ...) end
  end
end

-- 43.26 (item, n): the same give, kind 4 (no "found" line) - replaces round 6's printed line
function M.natives(s, nat)
  nat[43] = nat[43] or {}
  nat[43][26] = function(_, th, n)
    local function A(k) local v = n.top(k); return v and type(v.v) == "number" and v.v or 0 end
    local item, cnt = A(1), math.max(1, A(2))
    return s:wait(th, "message", function(w)
      M.give(s, 4, item, cnt, function() w.closed = true end)
    end, function(w) return w.closed end)
  end
end

function M.hudLine(f)
  local st = M.stats
  return ("xd21 treasures here %d placed %d opened %d given %d"):format(f and f.box21 and #f.box21 or 0, st.placed, st.opened, st.given)
end

return M
