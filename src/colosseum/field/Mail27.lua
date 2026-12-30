-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE P*DA'S E-MAILS AND THE WORLD MAP'S UNLOCK RULE (round 27), from the
-- tables Mail27Import keeps (colosseum_mail27.lua).
--
-- FROM THE GAME'S CODE:
--   * native 173 (start.dol 0x801D2080) = an e-mail ARRIVES: unless the mail
--     is already in the received list (0x801D1E50), 0x801D1D58 appends its id
--     to the save's list (block 10: up to 0x200 u16 ids, the count at +0x400)
--     and marks it unread (a bit at +0x402), then the arrival notice starts
--     (one at a time: 0x80457390). The script goes on at once (no wait).
--   * reading a mail (0x801D228C): the row's +0x20 flag is SET (unless 0 /
--     0xFFFFFFFF) - the scripts wait on these (Agate's grandparents' house:
--     flag 3531 = mail 0 read -> its F14 sets 1070, Mt. Battle's place on the
--     map); +0x24 runs a common-script function (not run: the port does not
--     run the common script).
--   * the world map (0x80025730): a place row is shown when its flag is 0 or
--     set; the cursor starts on the row of the current floor; floor 0x66 goes
--     to 0x7B once flag 0x45D is set; picking the current floor (or 0x7A /
--     0x0F, the same place) is no journey.
-- RECONSTRUCTED: the e-mail page (a list of the received mails - subject and
-- sender, newest first, unread marked - and the body on A; the game's own
-- e-mail windows, 0x8004C120, are not read), the arrival notice (its sound and
-- picture are not ported: the mail just arrives), the received list's save
-- (colosseum_mail27.lua beside the field save, not the game's block 10), the
-- world map stays a list (the map model, its parts and the neighbour table are
-- not drawn). SAVE REPAIR (a save made before round 27, when native 173 was
-- not handled): a mail whose sending call is followed at once by a flag set
-- (n173(k); n78(f)) counts as received when that flag is set.

local M = {}
M.N = 173
M.SAVE_FILE = "colosseum_mail27.lua"
M.DATA = "data/generated/colosseum_mail27.lua"
M.EMAIL_ROW = 14034           -- the P*DA list's e-mail entry (FieldPdaScreen.PAGE_TITLE)
M.EMAIL_TITLE = 14003
M.stats = { received = 0, already = 0, read = 0, flagsSet = 0, repaired = 0, opened = 0, mapRows = 0 }

local function num(v) return type(v) == "number" and v or 0 end

-- ---- data -------------------------------------------------------------------------------------
local docCache = setmetatable({}, { __mode = "k" })
function M.doc(f)
  local cache = f and f.cache
  if not cache then return nil end
  local d = docCache[cache]
  if d == nil then
    local ok, v = pcall(function() return cache:loadLua(M.DATA) end)
    d = ok and type(v) == "table" and v or false
    docCache[cache] = d
  end
  return d or nil
end

function M.row(f, id)
  local d = M.doc(f)
  return d and d.mails and d.mails[id]
end

-- ---- the received list ------------------------------------------------------------------------
-- st = { list = { ids in arrival order }, unread = { [id] = true } }
function M.state(f)
  if not f then return nil end
  if f.mail27 then return f.mail27 end
  local st
  -- the list belongs to the field save beside it (a new game has none: no stale list)
  local hasSave = love and love.filesystem and love.filesystem.getInfo
    and love.filesystem.getInfo(require("src.colosseum.field.FieldShop").SAVE_FILE) ~= nil
  if hasSave then
    local ok, src = pcall(love.filesystem.read, M.SAVE_FILE)
    if ok and type(src) == "string" then
      local chunk = loadstring(src)
      if chunk then setfenv(chunk, {}); local ok2, v = pcall(chunk); if ok2 and type(v) == "table" then st = v end end
    end
  end
  if not st then
    st = { list = {}, unread = {} }
    f.mail27 = st
    pcall(M.repair, f, st)
  end
  st.list, st.unread = st.list or {}, st.unread or {}
  f.mail27 = st
  return st
end

function M.save(f)
  local st = f and f.mail27
  if not (st and love and love.filesystem) then return false end
  local out = { "return { list = {" }
  for _, id in ipairs(st.list) do out[#out + 1] = tostring(id) .. "," end
  out[#out + 1] = "}, unread = {"
  for id, v in pairs(st.unread) do if v then out[#out + 1] = ("[%d]=true,"):format(id) end end
  out[#out + 1] = "} }\n"
  local text = table.concat(out)
  -- droid602: through the field's save queue (its worker writes; 0.3 - 1.1 s on the main thread was measured on a busy disk when a mail arrived)
  local SQ = package.loaded["src.colosseum.field.SaveQueue42"]
  if SQ and SQ.active() then return SQ.deferred(function() return pcall(love.filesystem.write, M.SAVE_FILE, text) end) end
  return pcall(love.filesystem.write, M.SAVE_FILE, text)
end

function M.has(st, id)
  for i, v in ipairs(st.list) do if v == id then return i end end
  return nil
end

-- native 173: the mail arrives (0x801D2080)
function M.receive(f, id)
  local st = M.state(f)
  if not st then return false end
  if M.has(st, id) then M.stats.already = M.stats.already + 1; return false end
  if #st.list >= 0x200 then return false end
  st.list[#st.list + 1] = id
  st.unread[id] = true
  M.stats.received = M.stats.received + 1
  M.save(f)
  return true
end

-- reading a mail (0x801D228C): the +0x20 flag
function M.read(f, id)
  local st = M.state(f)
  if st then st.unread[id] = nil end
  M.stats.read = M.stats.read + 1
  local r = M.row(f, id)
  local fl = r and r.flag
  if fl and fl ~= 0 and fl ~= 0xFFFFFFFF and f.flags then
    f.flags:set(fl, 1)
    M.stats.flagsSet = M.stats.flagsSet + 1
  end
  M.save(f)
  return fl
end

-- the save repair: n173(k) followed at once by n78(flag) - the mail came when the flag did
function M.repairPairs(cache, archives)
  local S = require("src.colosseum.ScriptCode")
  local pairs_ = {}
  for _, a in ipairs(archives) do
    local ok, s = pcall(function() return cache:read("data/generated/colosseum_scripts/" .. a .. ".scd") end)
    local h = ok and type(s) == "string" and S.parse(s)
    if h then
      for fn = 0, h.count - 1 do
        local calls = S.calls(s, h, fn)
        for i, c in ipairs(calls) do
          local nx = calls[i + 1]
          if c.native == M.N and type(c.args[1]) == "number" and nx and nx.native == 78 and type(nx.args[1]) == "number" then
            pairs_[#pairs_ + 1] = { mail = c.args[1], flag = nx.args[1], room = a }
          end
        end
      end
    end
  end
  return pairs_
end

function M.repair(f, st)
  if not (f and f.cache and f.flags) then return end
  local ok, fl = pcall(function() return f.cache:loadLua("data/generated/colosseum_floor21.lua") end)
  local archives = {}
  for _, r in ipairs(ok and type(fl) == "table" and fl.floors or {}) do if r.archive then archives[#archives + 1] = r.archive end end
  for _, p in ipairs(M.repairPairs(f.cache, archives)) do
    if f.flags:test(p.flag) and not M.has(st, p.mail) then
      st.list[#st.list + 1] = p.mail
      st.unread[p.mail] = true
      M.stats.repaired = M.stats.repaired + 1
    end
  end
  M.save(f)
end

-- ---- the world map ----------------------------------------------------------------------------
-- the places shown (0x80025730): { name, rid, ix } in the table's order, or nil (no table)
function M.mapList(f, here)
  local d = M.doc(f)
  if not (d and d.places and #d.places > 0) then return nil end
  local byRid = {}
  for i, rec in ipairs(f.rooms or {}) do
    if rec.archive == rec.name and rec.field and rec.field.rid then byRid[rec.field.rid] = byRid[rec.field.rid] or { i = i, name = rec.archive } end
  end
  local sp = d.special or {}
  local list, sel = {}, 1
  for _, p in ipairs(d.places) do
    local shown = p.flag == 0 or (f.flags and f.flags:test(p.flag))
    if shown then
      local floor = p.floor
      if sp.from and floor == sp.from and f.flags and f.flags:test(sp.flag) then floor = sp.to end
      local r = byRid[floor]
      if r then
        list[#list + 1] = { ix = r.i, name = r.name, rid = floor, part = p.part }
        if here and (p.floor == here or floor == here) then sel = #list end
      end
    end
  end
  M.stats.mapRows = #list
  return list, sel
end

-- no journey: the current floor, or the pair of floors that are one place
function M.sameFloor(f, a, b)
  if a == b then return true end
  local d = M.doc(f)
  for _, pr in ipairs(d and d.same or {}) do
    if (pr[1] == a and pr[2] == b) or (pr[1] == b and pr[2] == a) then return true end
  end
  return false
end

-- ---- installs ---------------------------------------------------------------------------------
function M.natives(scripts, t)
  local H = require("src.colosseum.ScriptNatives").HANDLED
  H[M.N] = true
  t[M.N] = function(_, _, a)
    pcall(M.receive, scripts and scripts.f, num(a[2]))
    return 0
  end
end

-- the field's world map (FieldMenus) lists the game's places
function M.installMap(E)
  if not E or E._mail27 then return end
  E._mail27 = true
  local oRooms, oOpen, oKey = E.mapRooms, E.openMap, E.menuKey
  -- picking the current place (or its twin floor) is no journey (0x80025730)
  function E:menuKey(key)
    if self.map and not self.choiceBox and E.A_KEYS and E.A_KEYS[key] then
      local d = self.map.list[self.map.sel]
      local here = self.f and self.f.rec and self.f.rec.field and self.f.rec.field.rid
      if d and d.part and here and M.sameFloor(self.f, d.rid, here) then self.map = nil; M.stats.noJourney = (M.stats.noJourney or 0) + 1; return true end
    end
    return oKey(self, key)
  end
  function E:mapRooms()
    local here = self.f and self.f.rec and self.f.rec.field and self.f.rec.field.rid
    local ok, list, sel = pcall(M.mapList, self.f, here)
    if ok and list then self._mapSel27 = sel; return list end
    return oRooms(self)
  end
  function E:openMap()
    self._mapSel27 = nil
    oOpen(self)
    if self.map and self._mapSel27 then self.map.sel = math.min(#self.map.list, self._mapSel27) end
  end
end

-- the P*DA's e-mail entry (FieldBag after FieldPdaScreen)
local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true }

local function bodyLines(f, W, id)
  local s = W and W:text(id)
  if not s then return {} end
  local N = require("src.colosseum.field.FieldNames")
  local names = N.get(f)
  s = s:gsub("\1%+", function() return names.player end):gsub("\1,", function() return names.partner end)
  s = s:gsub("\1[%z\3]", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")
  local out = {}
  for ln in (s .. "\n"):gmatch("(.-)\n") do out[#out + 1] = ln end
  while #out > 0 and out[#out] == "" do out[#out] = nil end
  return out
end

function M.installBag(B)
  if not B or B._mail27 then return end
  B._mail27 = true
  local oKey, oDraw = B.keypressed, B.draw
  function B:keypressed(key)
    local u = self.ui
    if u and u.kind == "pda" and u.mail27 then
      local m = u.mail27
      local st = M.state(self.f)
      local list = m.list
      if m.open then
        if AK[key] or BK[key] then m.open = nil end
        return true
      end
      local n = #list
      if key == "up" or key == "w" then if n > 0 then m.sel = (m.sel - 2) % n + 1 end
      elseif key == "down" or key == "s" then if n > 0 then m.sel = m.sel % n + 1 end
      elseif BK[key] then u.mail27 = nil
      elseif AK[key] and list[m.sel] then
        m.open = list[m.sel]
        M.read(self.f, m.open)
      end
      return true
    end
    if u and u.kind == "pda" and not u.page and u.pda and u.pda.phase == "page" and AK[key] then
      local r = u.pda.rows and u.pda.rows[u.pda.sel]
      if r and r.m == M.EMAIL_ROW then
        local st = M.state(self.f)
        local list = {}
        for i = #(st and st.list or {}), 1, -1 do list[#list + 1] = st.list[i] end -- newest first (reconstructed)
        u.mail27 = { sel = 1, list = list }
        M.stats.opened = M.stats.opened + 1
        return true
      end
    end
    return oKey(self, key)
  end
  function B:draw(L)
    oDraw(self, L)
    local u = self.ui
    if not (u and u.kind == "pda" and u.mail27) then return end
    local GameUi = require("src.colosseum.field.GameUi")
    local W = require("src.colosseum.field.GameWindows").get(self.f)
    local ui = GameUi.get(self.f)
    if not (W and ui) then return end
    local m = u.mail27
    local st = M.state(self.f)
    local g = love.graphics
    ui:begin(L)
    g.setColor(1 / 255, 33 / 255, 12 / 255, 0.97)
    g.rectangle("fill", 24, 96, 592, 330)
    g.setColor(30 / 255, 240 / 255, 0, 1)
    g.rectangle("line", 24, 96, 592, 330)
    local th = ui:lineHeight(1)
    ui:text(1, W:label(M.EMAIL_TITLE, ui, 1) or "e-mail", 44, 104, { color = { 30 / 255, 240 / 255, 0, 1 } })
    if m.open then
      local r = M.row(self.f, m.open)
      if r then
        ui:text(1, W:label(r.subject, ui, 1) or "?", 44, 104 + th + 4, { color = { 1, 1, 1, 1 } })
        ui:text(1, W:label(r.sender, ui, 1) or "?", 44, 104 + 2 * th + 4, { color = { 30 / 255, 240 / 255, 0, 1 } })
        local y = 104 + 3 * th + 14
        for _, ln in ipairs(bodyLines(self.f, W, r.body)) do
          ui:text(1, ln, 44, y, { color = { 1, 1, 1, 1 } })
          y = y + th
        end
      end
    elseif #m.list == 0 then
      ui:text(1, "-", 44, 104 + th + 8, { color = { 1, 1, 1, 1 } })
    else
      local top = math.max(1, m.sel - 7)
      for i = top, math.min(#m.list, top + 7) do
        local id = m.list[i]
        local r = M.row(self.f, id)
        local y = 104 + (i - top + 1) * (th + 6) + 4
        local unread = st and st.unread[id]
        local c = i == m.sel and { 30 / 255, 240 / 255, 0, 1 } or { 1, 1, 1, 1 }
        ui:text(1, (unread and "* " or "  ") .. (r and W:label(r.subject, ui, 1) or ("#" .. id)), 44, y, { color = c })
        local sn = r and W:label(r.sender, ui, 1)
        if sn then ui:text(1, sn, 600 - ui:textWidth(1, sn), y, { color = c }) end
      end
    end
    ui:finish()
  end
end

-- the field save writes the list too (they stay one save)
function M.installSave(S)
  if not S or S._mail27 then return end
  S._mail27 = true
  local oSave = S.save
  function S:save(...)
    local ok = oSave(self, ...)
    if ok and self.f and self.f.mail27 then pcall(M.save, self.f) end
    return ok
  end
end

function M.install(scripts, t)
  local f = scripts and scripts.f
  if f then pcall(M.state, f) end
  M.natives(scripts, t)
  pcall(function() M.installMap(getmetatable(f and f.events) and getmetatable(f.events).__index or require("src.colosseum.field.FieldEvents")) end)
  pcall(function() M.installBag(require("src.colosseum.field.FieldBag")) end)
  pcall(function() M.installSave(require("src.colosseum.field.FieldShop")) end)
end

return M
