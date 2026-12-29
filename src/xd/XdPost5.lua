-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-POSTGAME-5 (-- xdpost5): THE BATTLE CD PLAYER (REALGAM TOWER D4_tower_1F_3 battle_enter / virtual_battle).
-- Installed by Xd28Post after XdPost4. Env XDPOST5=0: all of it off (the natives stay unhandled, as before).
-- FROM CODE (start.dol USA; class 38 table 0x8040BD90, entry = fn - 16; the CD state 0x8043B070):
--   * 38.51 = 0x801C1678: 0x800A1390 (state +0x08 = 0 = CHOOSE, floor 0x389) then 0x80125D58 (the floor runs): the CD
--     menu; the pick -> +0x17 (the CD number, 0 = none / cancel - 0x800A0A3C / 0x800A0B0C).
--   * 38.52 = 0x801C1684: +0x17 (byte). The script prints "number = %d", 0 = cancelled.
--   * 38.60 = 0x801C17A8: 0x800A1350 (+0x17 != 0 -> +0x08 = 1 = BATTLE, floor 0x389) then 0x80125D58: the CD's battle,
--     battle 14 (0x801F19CC (0xE); row kind 15, the sim kind) with the CD row set (0x801F14C8): the sides from the CD row (+0x08 the player's Virtual trainer, +0x0C the foe's),
--     the style +0x02, the field +0x04 (0x8020CA8C), the turn limit +0x01 (0x801EF240 / 0x80209480: turn count >
--     limit ends it, 0x801F3DAC (0, 3) = lost). The result: 0x801F0E94 (0xE) = battle 14's -> +0x18 (u16).
--   * 38.53 = 0x801C1698: +0x18 (u16). virtual_battle tests 2 = won (58089, first_clear's prize from its arrays,
--     disk_check(1) = every CD's flag set -> 15000 POKe COUPONS); else 58093.
--   The CD rows: XdBcdImport (xd_bcd41.lua, a NEXT CACHE candidate). Without that file the natives answer 0 (no CD).
-- PORT / FITTED:
--   * the menu is the port's choice box, labelled "BATTLE CD nn" (the game's floor 0x389 draws the titles from the
--     battle_disk textures uv_str_disk_00/01 - not decoded; the title ids 58001 .. are in no message table on the disc).
--     xdre42 (cache 42): battle_disk.fsys is kept as read in xd_ui4/battle_disk (XdUiImport); XdGtx decodes uv_str_disk_00
--     (368x248: the CD panel art - slots, VS) and uv_str_disk_01 (320x480: the disc background) - NEITHER holds the titles;
--     58077 .. (the menu's own lines) are in xd_text/battle_disk.D4_tower_1F_3. The titles: look in the 0x30 sets disk_vs_00/01.
--     It lists the CDs in the bag (key items 534 .. 583 = BATTLE CD 01 .. 50: 560 = CD 27, Xd6Field.itemRow).
--   * the battle is a synthetic battle row (id M.BASE + n) of the sim kind (XdBattle.SIM_KIND 0x0F = battle 14's kind:
--     the Virtual "_p" team as the player's, no EXP, the party untouched), the CD row's sides / style / field on it.
--   * the CLEARED flag (row +0x1C) is set on a win here (the script reads it
--     back through its own array in disk_check and the menu marks it - 0x8005D018).
--     xdpost6 TRACED: the battle's end 0x80209138 -> (won branch 0x801F2434) 0x801F1E80 (battle 14 / 15 with a CD row,
--     0x801F14D8) -> 0x8028BFB8 (row, 1) = value store set of row +0x1C. Lessons (battle 13) never set it. Matches the port.
--   * held items: every deck POKeMON now holds its DPKM +0x04 item (see install).

local M = { ON = os.getenv("XDPOST5") ~= "0" }
M.BASE = 0x10000
M.ITEM0 = 533 -- BATTLE CD n = key item 533 + n
M.CDS = 50
M.EXIT_TEXT = 57038 -- 0x8005CE2C: the lesson list's 0 entry
M.stats = { menus = 0, picked = 0, battles = 0, won = 0, lost = 0, timeouts = 0, nodata = 0, lessons = 0, simField = 0 }

local function log(s, line) if s and s.log then pcall(s.log, s, "xdpost5 " .. line) end end

function M.load(f)
  if M._rows ~= nil then return M._rows or nil end
  local ok, t = pcall(function() return f.cache:loadLua(require("src.xd.XdBcdImport").PATH) end)
  M._rows = (ok and type(t) == "table" and t.bcd41 and t.bcd41.rows) or false
  M._doc = M._rows and t.bcd41 or nil
  return M._rows or nil
end

-- (pure) 40.57's labels: the lesson rows' titles, the 0 entry = EXIT (57038); text(id) -> string or nil
function M.lessonLabels(lessons, count, rows, text)
  local out = {}
  for i = 0, (count or 0) - 1 do
    local r = lessons[i] ~= 0 and rows[lessons[i]] or nil
    local id = r and r.title or M.EXIT_TEXT
    local t = text and text(id) or nil
    t = t and t:gsub("\1.", ""):gsub("\n.*", "") or ""
    out[#out + 1] = t ~= "" and t or tostring(id)
  end
  return out
end

-- (pure) 40.57's answer for a 0-based pick: the pick, or -1 for the EXIT row / B
function M.lessonPick(pick, count)
  if type(pick) ~= "number" or pick < 0 or pick >= (count or 0) - 1 then return -1 end
  return pick
end

-- (pure) the CDs the bag holds, in CD order: { n, ... }
function M.owned(bag, rows)
  local out = {}
  for n = 1, M.CDS do
    local r = rows and rows[n]
    if r and (r.fTrainer or 0) > 0 and ((bag and bag[M.ITEM0 + n]) or 0) > 0 then out[#out + 1] = n end
  end
  return out
end

-- (pure) a DPKM row's held item from the import's raw (+0x04 .. +0x13 as hex): +0x04 u16, 0 = none
function M.heldOf(raw)
  if type(raw) ~= "string" or #raw < 4 then return nil end
  local v = tonumber(raw:sub(1, 4), 16)
  return (v and v > 0) and v or nil
end

-- (pure) the synthetic battle row of CD row r
function M.battleRow(r, simKind)
  return { kind = simKind or 0x0F, style = r.style, field = r.field ~= 0 and r.field or nil, name = r.title,
    sides = { { deck = r.fDeck, trainer = r.fTrainer } }, bcd = true }
end

-- (pure) the turn rule: the battle is lost when `turns` finished turns reach the limit with the foe still up
function M.timedOut(limit, turns, over)
  return (limit or 0) > 0 and not over and (turns or 0) >= limit
end

-- (pure) the menu labels: "BATTLE CD nn", a mark when its CLEARED flag is set
function M.labels(list, rows, flagOf)
  local out = {}
  for i, n in ipairs(list) do
    local r = rows[n]
    out[i] = ("BATTLE CD %02d"):format(n) .. ((r and r.flag and flagOf and flagOf(r.flag) ~= 0) and "  *" or "")
  end
  return out
end

local function limitTurns(me, limit)
  local oRun = me.runTurn
  me.runTurn = function(self, ...)
    local r = oRun(self, ...)
    if M.timedOut(limit, self.stats and self.stats.turns, self.b and self.b.over) then
      for i = #self.queue, 1, -1 do if self.queue[i].t == "command" then table.remove(self.queue, i); break end end
      self.b.over = true
      self:push({ t = "end", result = "lost" })
      M.stats.timeouts = M.stats.timeouts + 1
    end
    return r
  end
end

function M.natives(s, nat)
  nat[38] = nat[38] or {}
  local St = require("src.xd.XdState")
  local function st() return s.state or St.get() end
  -- XS:wait re-enters a blocking native every frame: the set-up runs only on the first entry (fresh)
  local function fresh(th, kind) local w = th and th.xw; return not (w and w.pc == th.pc and w.kind == kind) end
  nat[38][51] = function(_, th)
    local rows = s.f and M.load(s.f)
    if fresh(th, "menu") then
      M.cd = 0
      M.stats.menus = M.stats.menus + 1
      if not rows then M.stats.nodata = M.stats.nodata + 1; log(s, "38.51: no BATTLE CD table (xd_bcd41.lua) - no CD"); return 0 end
    end
    if not rows then return 0 end
    local list = M.owned(st().items or st().bag, rows) -- XdState keeps the bag in .items (Xd6Field's shop.st.bag)
    if #list == 0 then log(s, "38.51: no BATTLE CD in the bag"); return 0 end
    return s:wait(th, "menu", function(w)
      log(s, ("38.51: the CD menu, %d CD(s) in the bag"):format(#list))
      local labels = M.labels(list, rows, function(id) return St.val(st(), id) end)
      local ev = s.f and s.f.events
      if not ev then w.closed = true; return end
      ev.choiceBox = { sel = 1, opts = labels, cb = function(pick)
        local k = type(pick) == "number" and pick + 1 or nil
        M.cd = (k and list[k]) or 0
        if M.cd > 0 then M.stats.picked = M.stats.picked + 1 end
        log(s, "38.51: picked CD " .. tostring(M.cd))
        w.closed = true
      end }
    end, function(w) return w.closed end)
  end
  -- 40.57 = 0x801C374C -> 0x8005EEC8: the BATTLE SIM lesson menu (window 0xB8) - only in room 0x8D (else line 0xEFF7 and
  -- -1; the port does not check the room). The pick k sets the sim battle's CD row (0x801F14C8 (lessons[k])), whose
  -- +0x04 field the sim kind takes (0x8020CA8C); the EXIT row or B -> -1.
  nat[40] = nat[40] or {}
  nat[40][57] = function(_, th)
    local rows = s.f and M.load(s.f)
    local doc = M._doc
    if not (rows and doc and doc.lessons) then
      if fresh(th, "menu") then log(s, "40.57: no lesson list (xd_bcd41.lua) - -1") end
      return -1
    end
    return s:wait(th, "menu", function(w)
      M.stats.lessons = M.stats.lessons + 1
      M.simRow = nil
      w.result = -1
      local labels = M.lessonLabels(doc.lessons, doc.lessonCount, rows, function(id) return s.text and s:text(id) end)
      log(s, ("40.57: the BATTLE SIM lessons, %d rows"):format(#labels))
      local ev = s.f and s.f.events
      if not ev then w.closed = true; return end
      ev.choiceBox = { sel = 1, opts = labels, cb = function(pick)
        local res = M.lessonPick(pick, doc.lessonCount)
        if res >= 0 then M.simRow = rows[doc.lessons[res]] end
        log(s, "40.57: picked " .. tostring(res))
        w.result = res
        w.closed = true
      end }
    end, function(w) return w.closed end)
  end
  nat[38][52] = function() return M.cd or 0 end
  nat[38][53] = function() return M.result or 0 end
  nat[38][60] = function(_, th)
    local rows = s.f and M.load(s.f)
    local n = M.cd or 0
    local r = rows and rows[n]
    if not r then if fresh(th, "battle") then M.result = 0; log(s, "38.60: no CD set") end; return 0 end
    local XB = require("src.xd.XdBattle")
    local d = XB.data(s.f)
    if not (d and d.xd and d.xd.battles) then M.result = XB.LOST; return 0 end
    local id = M.BASE + n
    return s:wait(th, "battle", function(w)
      M.result = 0
      d.xd.battles[id] = M.battleRow(r, XB.SIM_KIND)
      M.stats.battles = M.stats.battles + 1
      local ok, why = XB.start(s, id, function(result)
        M.result = result
        if result == XB.WON then
          M.stats.won = M.stats.won + 1
          if (r.flag or 0) > 0 then St.setFlag(st(), r.flag, true) end
        else M.stats.lost = M.stats.lost + 1 end
        log(s, ("38.60: CD %d ended %s (turn limit %d)"):format(n, result == XB.WON and "won" or "lost", r.turns or 0))
        w.ended = true
      end)
      if not ok then
        M.result = XB.LOST
        log(s, ("38.60: CD %d battle not started (%s)"):format(n, tostring(why)))
        w.ended = true
        return
      end
      if s.f.battle and (r.turns or 0) > 0 then limitTurns(s.f.battle, r.turns) end
      log(s, ("38.60: CD %d battle: Virtual %d vs %d, style %d, field %d, turn limit %d"):format(n, r.pTrainer or 0,
        r.fTrainer or 0, r.style or 0, r.field or 0, r.turns or 0))
    end, function(w) return w.ended end)
  end
end

function M.install(XS)
  if M._done then return end
  M._done = true
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    if M.ON then pcall(M.natives, s, nat) end
    return nat
  end
  -- HELD ITEMS OF DECK POKeMON (FROM CODE): the trainer builder reads DPKM +0x04 (0x801FBD44 -> 0x8028BBFC) and gives it
  -- (0x801FC210 -> 0x80140A5C (mon, item, 1) -> 0x801482D4). The port's XdBattle.trainer gave none (USA disc: Virtual 49
  -- of 278 rows, Colosseum 169 / 318, Imasugu 78 / 80, Story 24 / 822). Env XDPOST5_ITEMS=0: off.
  local XBt = require("src.xd.XdBattle")
  local oT = XBt.trainer
  XBt.trainer = function(d, deckNo, idx)
    local out = oT(d, deckNo, idx)
    if M.ON and os.getenv("XDPOST5_ITEMS") ~= "0" and out and out.party then
      local okR, rows = pcall(function() return require("src.xd.Xd22Battle").trainerRows(d, deckNo, idx) end)
      for i, src in ipairs(out.party) do
        local it = okR and rows and rows[i] and M.heldOf(rows[i].raw)
        if it and src.item == nil then src.item = it; M.stats.items = (M.stats.items or 0) + 1 end
      end
    end
    return out
  end
  -- THE BATTLE SIM's battle: 40.57 sets the battle record's CD row (0x801F14C8) and battle 13 (0x801F19CC (0xD); kind 14);
  -- battles of kinds 14 / 15 that carry a CD row take their sides and field from it (0x8020CA8C: +0x04; the sides +0x08 /
  -- +0x0C). Kit run p5c: lesson 1 = 42.17 (13) fought Vdisk01_e with the player's own party (EXP given). Now a kind 14 /
  -- 15 battle after a 40.57 pick fights the lesson row's Tutor teams (the "_p" team as the player's, the sim kind: no
  -- EXP) on its field; the pick is used once.
  local XB = require("src.xd.XdBattle")
  local oNew = XB.new
  XB.new = function(f, id, opts)
    local sr = M.simRow
    local d = M.ON and sr and XB.data(f)
    local row = d and d.xd and d.xd.battles and d.xd.battles[id]
    if not (row and (row.kind == 14 or row.kind == XB.SIM_KIND) and not row.bcd and (sr.fTrainer or 0) > 0) then return oNew(f, id, opts) end
    M.simRow = nil
    local tmp = {}
    for k, v in pairs(row) do tmp[k] = v end
    local syn = M.battleRow(sr, XB.SIM_KIND)
    tmp.kind, tmp.sides, tmp.style = syn.kind, syn.sides, syn.style or tmp.style
    tmp.field = syn.field or tmp.field
    d.xd.battles[id] = tmp
    M.stats.simField = M.stats.simField + 1
    local ok, b, why = pcall(oNew, f, id, opts)
    d.xd.battles[id] = row
    if not ok then error(b, 0) end
    return b, why
  end
end

return M
