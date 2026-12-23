-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE P*DA'S SNAG LIST (fix-core 2, user report "the SNAG LIST is empty").
--
-- CAUSE (port): the P*DA's Snag List page (FieldWindows.PAGES[14035]) drew its windows with no rows at all -
-- FieldWindows.pageRows only ever filled the Strategy Memo's; nothing read the game's data.
-- FROM CODE (start.dol): the Snag List (0x8003C7C0) walks its entries (Shadow ids) and asks the SHADOW TABLE
-- (common_rel r13 - 0x78B4, 0x38-byte rows, field/Shadow22Import) per row: +0x1C (0x801EE614), +0x16 (0x801EE8F4),
-- +0x12 the SNAGGED flag (0x801EEAD0) and +0x14 (0x801EEC74): state 2 = not snagged, else 0 / 1 by +0x14; the
-- entry's place name through +0x0A (0x801EE750). The met flag +0x0C is set when the Shadow POKeMON is met in a
-- battle (0x801EE958). So the list's data source is the flags the port already keeps in the save (snag: set by
-- the port's snag since round 22) - only the page was missing.
-- PORT: the rows = every Shadow id whose MET or SNAGGED flag is set, by Shadow id; species / level from the Shadow
-- table (battle/Battle19's import); state: SNAGGED, PURIFIED (the snagged POKeMON is purified: a party / PC member
-- with `purified` = that id), else MET. The met flag is now set when a Shadow POKeMON comes out in a field battle;
-- an old save is rebuilt from what it holds (party / PC Shadow members -> met + snagged flags).
-- RECONSTRUCTED: the +0x14 flag (not imported; PURIFIED comes from the party / PC instead), the place names
-- (+0x0A), the page's own layout (text rows over the page's windows) and the state words.
--
-- FULL POKeDEX (user request): COLOSSEUM+ always, the vanilla game when OPTIONS SNAG LIST = FULL POKeDEX
-- (ColoOptionsSettings "snagList", default SHADOW ONLY = the game's list): the entry opens the Strategy Memo's dex
-- (field/Memo2: every species, seen / caught) with the Shadow marks (SHADOW / SNAGGED / PURIFIED) of the species.
-- Seen / caught are kept for everything met or obtained: Memo2's battle hook (foes seen, party caught) plus, here,
-- the party and the PC every few seconds (gifts, trades, eggs, snags, old saves).

local M = {}
M.ON = true
M.VISIBLE = 10
M.COL = { ball = 64, pkmn = 124, trainer = 262, right = 556, y0 = 182, step = 24 } -- the table's columns (640 x 480)
M.stats = { rebuilt = 0, metSet = 0, owned = 0 }
local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true }

local function flagsOf(f) return f and ((f.scripts and f.scripts.flags) or f.flags) or nil end
local function test(fl, id) return fl and id and fl.test and fl:test(id) or false end

function M.shadowFlags(f)
  if not (f and f.cache) then return {} end
  if f._snag1 == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_shadow22.lua")
    f._snag1 = ok and type(v) == "table" and v.flags or false
  end
  return f._snag1 or {}
end

function M.shadowRows(f)
  local ok, d = pcall(function() return require("src.colosseum.battle.Battle19").data(f) end)
  return ok and d and d.shadow or {}
end

-- every party / PC member (table list)
function M.members(st)
  local out = {}
  for _, m in ipairs(st and st.party or {}) do out[#out + 1] = m end
  pcall(function() for _, box in ipairs(require("src.colosseum.field.Pc33").boxes(st)) do for _, m in pairs(box) do if type(m) == "table" then out[#out + 1] = m end end end end)
  return out
end

-- pure: the list's rows. flags = { [id] = { met, snag } }, rows = { [id] = { species, lv } }, isSet(flag) -> bool,
-- members = { {shadow=, purified=} }
function M.rows(flags, rows, isSet, members)
  local purified, held = {}, {}
  for _, m in ipairs(members or {}) do
    if m.purified then purified[m.purified] = true end
    if m.shadow and m.shadow ~= 0 then held[m.shadow] = true end
  end
  local out = {}
  for id, fl in pairs(flags or {}) do
    local snag = isSet(fl.snag) or held[id] or purified[id]
    local met = snag or isSet(fl.met)
    local r = rows and rows[id]
    if met and r and r.species then
      out[#out + 1] = { id = id, species = r.species, lv = r.lv, state = purified[id] and "purified" or (snag and "snagged" or "met") }
    end
  end
  table.sort(out, function(a, b) return a.id < b.id end)
  return out
end

-- old saves: the flags of what the save already holds
function M.rebuild(f, st)
  local fl = flagsOf(f)
  if not (fl and fl.set) then return 0 end
  local flags = M.shadowFlags(f)
  local n = 0
  for _, m in ipairs(M.members(st)) do
    local id = (m.shadow and m.shadow ~= 0 and m.shadow) or m.purified
    local row = id and flags[id]
    if row then
      if row.snag and not test(fl, row.snag) then fl:set(row.snag, 1); n = n + 1 end
      if row.met and not test(fl, row.met) then fl:set(row.met, 1); n = n + 1 end
    end
  end
  M.stats.rebuilt = M.stats.rebuilt + n
  return n
end

function M.mode()
  local PB = package.loaded["src.colosseum.plus.PlusBoot"]
  if PB ~= nil and PB.active ~= nil and PB.active ~= false then return "dex" end
  local ok, v = pcall(function() local S = require("src.colosseum.ColoOptionsSettings"); return S.get(S.load(), "snagList") end)
  return (ok and v == "dex") and "dex" or "shadow"
end

function M.memoPage(own)
  local FW = require("src.colosseum.field.FieldWindows")
  local p = FW.PAGES and FW.PAGES[14033]
  return p or own
end

local function shopSt(bag) local s = bag and bag.shop and bag:shop(); return s and s.st end

-- ---- the Shadow list page ----------------------------------------------------------------------
function M.key(bag, u, key)
  if M.mode() == "dex" then
    local own = u.page
    u.page = M.memoPage(own)
    local okM, r = pcall(function() return require("src.colosseum.field.Memo2").key(bag, u, key) end)
    if u.page ~= nil then u.page = own end -- (Memo2 clears u.page to leave)
    return okM and r
  end
  u.snag1 = u.snag1 or { sel = 1, top = 1 }
  local s = u.snag1
  local n = math.max(1, s.n or 1)
  if key == "up" or key == "w" then s.sel = (s.sel - 2) % n + 1
  elseif key == "down" or key == "s" then s.sel = s.sel % n + 1
  elseif AK[key] or BK[key] then u.page = nil; u.snag1 = nil; return true end
  if s.sel < s.top then s.top = s.sel elseif s.sel >= s.top + M.VISIBLE then s.top = s.sel - M.VISIBLE + 1 end
  return true
end

M.WORDS = { snagged = "SNAGGED", purified = "PURIFIED", met = "NOT SNAGGED" }
M.MARK = { snagged = { 1, 0.45, 0.85, 1 }, purified = { 0.55, 0.85, 1, 1 }, met = { 0.6, 0.6, 0.6, 1 } }

function M.draw(bag, W, ui, u, opts)
  local f = bag.f
  local st = shopSt(bag)
  if M.mode() == "dex" then
    local own = u.page
    u.page = M.memoPage(own) -- the dex draws its own windows (the Strategy Memo's), under the Snag List's title
    local okM, r = pcall(function() return require("src.colosseum.field.Memo2").draw(bag, W, ui, u, opts) end)
    u.page = own
    if okM and r then pcall(M.drawMarks, bag, ui, u, st) end
    return okM and r
  end
  if not u.snag1 then pcall(M.rebuild, f, st) end
  u.snag1 = u.snag1 or { sel = 1, top = 1 }
  local s = u.snag1
  local fl = flagsOf(f)
  local list = M.rows(M.shadowFlags(f), M.shadowRows(f), function(id) return test(fl, id) end, M.members(st))
  s.n = #list
  if s.sel > math.max(1, #list) then s.sel = math.max(1, #list) end
  local a = opts and opts.alpha or 1
  local Memo2 = require("src.colosseum.field.Memo2")
  local d = Memo2.data(f)
  for _, id in ipairs(u.page.windows or {}) do
    W:drawWindow(ui, id, { label = function(el) if el.e.m and el.e.m > 0 then return W:label(el.e.m, ui, 1), { 1, 1, 1, a }, 1, "left" end end })
  end
  local th = ui:lineHeight(1)
  local nS, nP = 0, 0
  for _, r in ipairs(list) do if r.state ~= "met" then nS = nS + 1 end; if r.state == "purified" then nP = nP + 1 end end
  local cur = list[s.sel]
  -- the page's table (windows 0x2B..0x31: the ball column, PKMN, TRAINER; one row element drawn per entry):
  -- the rows go into its PKMN column, the state into the TRAINER column (RECONSTRUCTED: the trainer names are not
  -- read; the place / trainer index +0x0A is not imported)
  if cur then
    ui:text(1, ("%s  Lv%d"):format(d and Memo2.name(d, cur.species) or ("#" .. cur.species), cur.lv or 0), 34, 100, { color = { 1, 1, 1, a } })
    ui:text(1, M.WORDS[cur.state], 34, 100 + th + 2, { color = M.MARK[cur.state] })
  end
  ui:text(0, ("SNAGGED %d  PURIFIED %d  MET %d"):format(nS, nP, #list), 236, 112, { color = { 0.6, 1, 0.6, a } })
  local x, y0, step = M.COL.pkmn, M.COL.y0, M.COL.step
  if #list == 0 then ui:text(1, "No SHADOW POKeMON yet.", x, y0, { color = { 0.7, 0.7, 0.7, a } }) end
  for i = s.top, math.min(#list, s.top + M.VISIBLE - 1) do
    local r = list[i]
    local y = y0 + (i - s.top) * step
    local name = d and Memo2.name(d, r.species) or ("#" .. r.species)
    local selc = i == s.sel
    if selc then love.graphics.setColor(1, 0.86, 0.35, 0.18 * a); love.graphics.rectangle("fill", M.COL.ball - 4, y - 2, M.COL.right - M.COL.ball + 8, step - 2) end
    ui:text(0, ("%02d"):format(r.id), M.COL.ball, y + 3, { color = { 0.8, 0.8, 0.8, a } })
    ui:text(1, name, x, y, { color = selc and { 1, 0.86, 0.35, a } or { 1, 1, 1, a } })
    ui:text(1, M.WORDS[r.state], M.COL.trainer, y, { color = M.MARK[r.state] })
  end
  return true
end

-- the dex's Shadow marks for the chosen species
function M.drawMarks(bag, ui, u, st)
  local m = u.memo
  local Memo2 = require("src.colosseum.field.Memo2")
  local d = Memo2.data(bag.f)
  local sp = m and d and (m.filter or d.list)[m.sel]
  if not sp then return end
  local f = bag.f
  local fl = flagsOf(f)
  local list = M.rows(M.shadowFlags(f), M.shadowRows(f), function(id) return test(fl, id) end, M.members(st))
  local best
  for _, r in ipairs(list) do if r.species == sp and (not best or r.state == "purified" or (r.state == "snagged" and best.state == "met")) then best = r end end
  if best then
    local B = Memo2.BOX or { x = 40 }
    local th = ui:lineHeight(1)
    ui:text(1, "SHADOW: " .. M.WORDS[best.state], B.x, 100 + 3 * (th + 2), { color = M.MARK[best.state] })
  end
end

-- ---- the record: Shadow POKeMON met in battle, every species owned ---------------------------------
function M.install()
  if M.installed then return end
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if not (okA and BA and BA.update) then return end
  M.installed = true
  local oUp = BA.update
  BA.update = function(self, dt, ...)
    local r = oUp(self, dt, ...)
    if M.ON and not self._snag1met and self.f and not self.f.battleMode5 and self.b then
      self._snag1met = true
      pcall(function()
        local fl = flagsOf(self.f)
        local flags = M.shadowFlags(self.f)
        for _, mon in ipairs(self.b.sides[2] and self.b.sides[2].party or {}) do
          local row = mon.shadowId and flags[mon.shadowId]
          if row and row.met and fl and fl.set and not test(fl, row.met) then fl:set(row.met, 1); M.stats.metSet = M.stats.metSet + 1 end
        end
      end)
    end
    return r
  end
end

-- every few seconds in the field: party + PC species are caught in the dex record (gifts, trades, eggs, old saves)
function M.tick(f, dt)
  if not M.ON or not f then return end
  M._t = (M._t or 0) + (dt or 0)
  if M._t < 3 then return end
  M._t = 0
  local shop = f.scripts and f.scripts.shop
  local st = shop and shop.st
  if not st then return end
  local Memo2 = require("src.colosseum.field.Memo2")
  local new = false
  for _, m in ipairs(M.members(st)) do if m.species and Memo2.meet(m.species, true) then new = true end end
  if new then M.stats.owned = M.stats.owned + 1; Memo2.dirty = false; Memo2.save() end
end

return M
