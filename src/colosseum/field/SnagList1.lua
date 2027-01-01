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
-- r96: order = { [id] = the save's met order } (optional): the game's list is sorted by it (see M.orderOf)
function M.rows(flags, rows, isSet, members, order)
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
  -- r96: FROM CODE (0x8003CF38, the list builder): every row's key = 0x801EE0BC = the save's met order (section 0xF
  -- +0x4A4 + id * 0x18, a signed halfword; -1 = none), shell-sorted ascending; the order is given the first time the
  -- Shadow POKeMON is met (0x801EE958 / 0x801EE67C: the section's +0 counter, then +1). No order (an old save) = -1
  -- (first), then by id.
  local function key(r) local o = order and order[r.id]; return type(o) == "number" and o or -1 end -- r96
  table.sort(out, function(a, b) local ka, kb = key(a), key(b); if ka ~= kb then return ka < kb end; return a.id < b.id end) -- r96
  return out
end

-- r96: the met order per Shadow id from the save's Shadow records (field/SnagDetail95 st.snag95[id].order)
function M.orderOf(st)
  local out = {}
  for id, r in pairs(st and type(st.snag95) == "table" and st.snag95 or {}) do
    if type(r) == "table" and type(r.order) == "number" then out[id] = r.order end
  end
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
  if s.fx then -- r97: the game takes no keys while the page fades (0x8003C7C0 states 2 / 4 only step the fade)
    local _, _, done = M.fadeAt(s.fx, love and love.timer and love.timer.getTime() or 0)
    if not done then return true end
    s.fx = nil
  end
  if M.DETAIL and s.detail then -- r95: the detail page's keys
    local was = s.detail
    local r = require("src.colosseum.field.SnagDetail95").key(u, key, AK, BK)
    if was and not s.detail then M.fadeStart(bag, s, "close", was) end -- r96: B = sound 0x25 + the page fades out, the list in
    return r
  end
  if M.DETAIL and AK[key] and not M.LEGACY and s.list and s.list[s.sel] then -- r95: A = the game's detail page (Dolphin snag93d)
    local r = require("src.colosseum.field.SnagDetail95").open(u, s.list[s.sel])
    if r then M.fadeStart(bag, s, "open") end -- r96: sound 0x24 + the list fades out, the page in
    return r
  end
  if key == "up" or key == "w" then s.sel = (s.sel - 2) % n + 1
  elseif key == "down" or key == "s" then s.sel = s.sel % n + 1
  elseif BK[key] or (AK[key] and M.LEGACY) then u.page = nil; u.snag1 = nil; return true end -- r93: A = the game's detail page (not made)
  if s.sel < s.top then s.top = s.sel elseif s.sel >= s.top + M.VISIBLE then s.top = s.sel - M.VISIBLE + 1 end
  return true
end

M.WORDS = { snagged = "SNAGGED", purified = "PURIFIED", met = "NOT SNAGGED" }
M.MARK = { snagged = { 1, 0.45, 0.85, 1 }, purified = { 0.55, 0.85, 1, 1 }, met = { 0.6, 0.6, 0.6, 1 } }

-- -- r93: THE LIST AS DOLPHIN SHOWS IT (kit colosseum/r90 dol90, K13_gym_done_outside -> START -> P*DA -> Snag List,
-- shots snag93b / snag93c): rows MAKUHITA "MIROR B.PEON  TRUDLY" (ball icon) and BAYLEEF "MYSTERY TROOP  VERDE" (met,
-- not snagged: no ball); every row's text yellow (222,222,24); the cursor = window 0x2E (sprite 344, the orange
-- outline across the three columns, home y 180 = row 1) moved down 24 per row; no counts line, no name / state
-- line over the table (the page's two y 91 text slots stay empty). Measured (640 x 480): the ball (the purple ball
-- inside sprite 353's rectangle of menu_028: its 22 x 22 ink at 231, 187, drawn 18 x 18 - the size is measured, not
-- read) at x 88, the text in font 4 (cell 13: MAKUHITA 60 wide = Dolphin's 59-60), names x 150, the class x 279, the trainer's name x 448, text top 185 + 24 per row.
-- The game's text slots (window 0x31): PKMN x 139 w 90, TRAINER x 276 w 270, y 181 + 24 per row (10 rows).
-- A on a row opens the game's detail page (portrait, TRAINER, STATS "Heart closed", "SNAG succeeded in <place>!")
-- - r95: field/SnagDetail95 (B goes back to the list). r95 correction: 0x801EE750 reads the SAVE's Shadow record
-- (+0x0A = the row's own id = the record's index; the record's +8 = the personality); the place is the record's
-- +0xC floor (0x801EEF40), see SnagDetail95.
M.GAME = { ball = 88, name = 150, cls = 279, tname = 448, y0 = 181, step = 24, cursorWin = 0x2E, ballSprite = 353,
  ballRect = { 231, 187, 22, 22 }, ballSize = 18, font = 4, ty = 3,
  color = { 222 / 255, 222 / 255, 24 / 255 } }
M.LEGACY = false -- r92's layout (number column, state words, counts line)
M.DETAIL = true -- r95: A on a row opens the game's detail page (field/SnagDetail95)

-- the trainer who holds a Shadow id (the lowest trainer id whose POKeMON rows carry it): { cls, name } or false
function M.trainerOf(f, sid)
  if not (f and sid) then return nil end
  f._snag93tr = f._snag93tr or {}
  local memo = f._snag93tr
  if memo[sid] ~= nil then return memo[sid] or nil end
  memo[sid] = false
  pcall(function()
    local d = require("src.colosseum.battle.BattleApp").data(f)
    local d19 = require("src.colosseum.battle.Battle19").data(f)
    local T = d and d.tables
    local ms = d19 and d19.monShadow
    if not (T and T.trainers and T.mons and ms) then return end
    local slots = require("src.colosseum.ColosseumTables").MON_SLOTS or 6
    -- the row must also be the Shadow POKeMON's species: SNAGEM HEAD EMOK's first row (battles 1-11) carries
    -- Shadow id 1 too, not as MAKUHITA (r93 s93b; Dolphin: MIROR B.PEON TRUDLY, battle 17)
    local srow = d19.shadow and d19.shadow[sid]
    -- (EMOK's is MAKUHITA too, at level 100 in a Poke Ball: the level must match the Shadow table's as well; a
    -- second pass without the checks if nothing matches)
    local strict = true
    local function holds(tid)
      local tr = T.trainers[tid]
      if type(tr) ~= "table" or not tr.first then return false end
      for j = 0, slots - 1 do
        local mon = T.mons[tr.first + j]
        if ms[tr.first + j] == sid then
          if not strict or not (srow and mon) then return true end
          if (not srow.species or mon.sp == srow.species) and (not srow.lv or not mon.lv or mon.lv == srow.lv) then return true end
        end
      end
      return false
    end
    -- the trainer of the lowest BATTLE that has it (the lowest trainer id alone picks the disc's unused test rows:
    -- r93 s93a showed MAKUHITA's as "GC???")
    local bids = {}
    for bid in pairs(T.battles or {}) do if type(bid) == "number" then bids[#bids + 1] = bid end end
    table.sort(bids)
    local best
    for pass = 1, 2 do
      strict = pass == 1
      for _, bid in ipairs(bids) do
        local b = T.battles[bid]
        for k = 2, #(b.sides or {}) do
          local tid = b.sides[k]
          if tid and tid > 0 and holds(tid) then best = tid; break end
        end
        if best then break end
      end
      if best then break end
    end
    if not best then return end
    local tr = T.trainers[best]
    local CN = require("src.colosseum.online.ColoClassNames")
    local name = tr.n and d.common and d.common[tr.n]
    name = name and CN.clean(name) or nil
    local cls = require("src.colosseum.field.UiFx1Msg").trainerClassName(f, best)
    memo[sid] = { tid = best, cls = cls, name = name }
  end)
  return memo[sid] or nil
end

-- r96: THE PAGE CHANGE (list <-> detail) FROM CODE (0x8003C7C0's states): A on a row -> state 2: sound table row 0x24
-- (0x80166AB8), the page's fade (+0x44) steps toward 0 (target +0x48) by 0x24(r31) / 0.25 a frame (= 0.25 s), then
-- state 3 closes 0x2F, opens the detail windows 0x33 / 0x34 and the fade goes back to 1; B there -> state 4: sound 0x25,
-- fade to 0, close 0x33, state 0 reopens the list (0x2F / 0x2E) with the cursor where it was (+0 is not reset), fade
-- to 1. Dolphin snag96a: the list out in ~8 frames (30 a second), the page in ~6; out ~8, the list in ~10.
-- The port: the keys switch at once (the game blocks them while it fades: not here), the picture fades out the page left
-- and in the page entered over M.FADE each (the whole page through WinAnim7.withAlpha; the title bar stays).
M.FADE = 0.25
M.SOUND = { open = 0x24, close = 0x25 }
M.FADE_ON = true
local function now96() return love and love.timer and love.timer.getTime() or 0 end
function M.fadeStart(bag, s, kind, entry)
  pcall(function() require("src.colosseum.ColosseumAudio").play(M.SOUND[kind], bag and bag.f and bag.f.cache) end)
  if M.FADE_ON and love and love.graphics then s.fx = { t0 = now96(), kind = kind, entry = entry } end -- r97: (headless: no picture, no fade)
end

-- r97: Dolphin snag96a f482..f490 / f366..f376: the page's TEXT fades over the whole step while its frame windows and the
-- portrait stay up until the last half (gone at the step's end). Returns the frame alpha, the text alpha for a fade alpha m.
-- r98: Dolphin snag96a frame by frame (f478..f507 close, f360..f389 open): the DETAIL page's frame windows and portrait stay
-- fully up while its text fades (f482..f489) and vanish at once (f490); the detail page comes in with its frames up at once
-- (f375) and the portrait box black for ~3 frames (the model appears f378). The LIST fades as one (frames and text
-- together, f364..f372 out, f492..f502 in). list = true: the list's page; else the detail page.
function M.fadeSplit(m, list)
  if list then return m, 1 end -- r98
  if m <= 0.001 then return 0, 0 end -- r98
  return 1, m -- r98
end
M.PORTRAIT_IN = 0.4 -- r98: the open fade's alpha before the portrait shows (Dolphin f375 -> f378 of a ~6-frame step)

-- r96: the fade's state at time t: alpha, and which page shows ("detail" entry or false = the list; nil = as is)
-- r99: Dolphin snag96a's CLOSE runs slower than 0.25 + 0.25 s: the page's text fades over ~8 frames (f482..f489), 2 frames
-- show nothing (f490 / f491), the list comes in over ~10 (f492..f502), at 30 a second. M.CLOSE99 = { out, gap, in } s.
M.CLOSE99 = { 8 / 30, 2 / 30, 10 / 30 }
function M.fadeAt(fx, t, F)
  if not fx then return 1, nil end
  local c9 = (not F and fx.kind == "close") and M.CLOSE99 -- r99
  if c9 then -- r99: out / black gap / in
    local e = t - fx.t0
    if e < 0 or e >= c9[1] + c9[2] + c9[3] then return 1, nil, true end
    if e < c9[1] then return 1 - e / c9[1], fx.entry end
    if e < c9[1] + c9[2] then return 0, fx.entry end
    return (e - c9[1] - c9[2]) / c9[3], nil
  end
  local k = (t - fx.t0) / (F or M.FADE)
  if k >= 2 or k < 0 then return 1, nil, true end
  if k < 1 then if fx.kind == "open" then return 1 - k, false end; return 1 - k, fx.entry end
  return k - 1, nil
end

function M.draw(bag, W, ui, u, opts)
  if M.mode() == "dex" or not (u and u.snag1 and u.snag1.fx) then return M.drawPage(bag, W, ui, u, opts) end
  local s = u.snag1
  local m, show, done = M.fadeAt(s.fx, now96())
  if done then s.fx = nil; return M.drawPage(bag, W, ui, u, opts) end
  local keep = s.detail
  if show ~= nil then s.detail = show or nil end
  local r = true
  local okA, A7 = pcall(require, "src.colosseum.front.WinAnim7")
  local fr, ta = M.fadeSplit(m, not s.detail) -- r97: frames / portrait up longer, the text fades (Dolphin); r98: list = one fade
  local o2 = {}; for k, v in pairs(opts or {}) do o2[k] = v end; o2.alpha = (o2.alpha or 1) * ta
  local hideP = s.detail and s.fx.kind == "open" and show == nil and m < M.PORTRAIT_IN -- r98: the portrait box black at first
  local function body() s.noPortrait = hideP or nil; r = M.drawPage(bag, W, ui, u, o2); s.noPortrait = nil end -- r98
  if okA and A7 and A7.withAlpha then local ok = pcall(A7.withAlpha, fr, body); if not ok then body() end else body() end
  s.detail = keep
  return r
end

function M.drawPage(bag, W, ui, u, opts) -- r96: (was M.draw) the page itself
  local f = bag.f
  local st = shopSt(bag)
  if M.mode() == "dex" then
    local own = u.page
    u.page = M.memoPage(own) -- the dex draws its own windows (the Strategy Memo's), under the Snag List's title
    local okM, r = pcall(function() return require("src.colosseum.field.Memo2").draw(bag, W, ui, u, opts) end)
    u.page = own
    if okM and r and not (u.memo and u.memo.area) then pcall(M.drawMarks, bag, ui, u, st) end -- dexw1: (not over the AREA page)
    return okM and r
  end
  if not u.snag1 then pcall(M.rebuild, f, st) end
  u.snag1 = u.snag1 or { sel = 1, top = 1 }
  local s = u.snag1
  local fl = flagsOf(f)
  local list = M.rows(M.shadowFlags(f), M.shadowRows(f), function(id) return test(fl, id) end, M.members(st), M.orderOf(st)) -- r96: met order
  s.n = #list
  s.list = list -- r95: the rows for A (the detail page)
  if s.sel > math.max(1, #list) then s.sel = math.max(1, #list) end
  local a = opts and opts.alpha or 1
  if M.DETAIL and s.detail then -- r95: the detail page (windows 0x33 / 0x34) in place of the list's windows
    local okD, r = pcall(function() return require("src.colosseum.field.SnagDetail95").draw(bag, W, ui, u, a) end)
    if okD and r then return true end
    s.detail = nil
  end
  local Memo2 = require("src.colosseum.field.Memo2")
  local d = Memo2.data(f)
  local G = M.GAME
  for _, id in ipairs(u.page.windows or {}) do
    local lab = { label = function(el) if el.e.m and el.e.m > 0 then return W:label(el.e.m, ui, 1), { 1, 1, 1, a }, 1, "left" end end }
    if id == G.cursorWin and not M.LEGACY then
      -- r93: the cursor window goes to the chosen row (no list: hidden)
      if #list > 0 then
        love.graphics.push(); love.graphics.translate(0, (s.sel - s.top) * G.step)
        W:drawWindow(ui, id, lab)
        love.graphics.pop()
      end
    elseif (id == 0x2B or id == 0x2C or id == 0x2D) and not M.LEGACY and #list <= M.VISIBLE then
      -- r94: the scroll arrows (0x2B / 0x2C) and the scroll knob (0x2D) are not drawn when the list fits (Dolphin snag93b)
    else
      W:drawWindow(ui, id, lab)
    end
  end
  if not M.LEGACY then return M.drawGame(bag, W, ui, u, list, a, d) end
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

-- r93: the rows as the game draws them (see M.GAME)
function M.drawGame(bag, W, ui, u, list, a, d)
  local G, s = M.GAME, u.snag1
  local Memo2 = require("src.colosseum.field.Memo2")
  local col = { G.color[1], G.color[2], G.color[3], a }
  if #list == 0 then return true end
  local tex = W:sprite(G.ballSprite)
  local br, fz = G.ballRect, G.font
  for i = s.top, math.min(#list, s.top + M.VISIBLE - 1) do
    local r = list[i]
    local y = G.y0 + (i - s.top) * G.step
    if r.state ~= "met" and tex then
      love.graphics.setColor(1, 1, 1, a)
      ui:drawRect(tex, br[1], br[2], br[3], br[4], G.ball, y + 1, G.ballSize, G.ballSize)
    end
    local ty = y + G.ty
    ui:text(fz, d and Memo2.name(d, r.species) or ("#" .. r.species), G.name, ty, { color = col })
    local tr = M.trainerOf(bag.f, r.id)
    if tr then
      if tr.cls then ui:text(fz, tr.cls, G.cls, ty, { color = col }) end
      if tr.name then ui:text(fz, tr.name, tr.cls and G.tname or G.cls, ty, { color = col }) end
    end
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
  if not best then -- play1: the + Shadow POKeMON have no disc flags, so none of them ever got its mark here
    pcall(function()
      local Boot = package.loaded["src.colosseum.plus.PlusBoot"]
      local store = Boot and Boot.active and Boot.active.store
      if not store then return end
      local PS = require("src.colosseum.plus.PlusShadow")
      local held, pure = {}, {}
      for _, mem in ipairs(M.members(st)) do if mem.purified then pure[mem.purified] = true end; if mem.shadow and mem.shadow ~= 0 then held[mem.shadow] = true end end
      for id, r in pairs(M.shadowRows(f)) do
        if r.plus and r.species == sp then
          local key = tostring(PS.keyOf(id))
          local state = pure[id] and "purified" or (held[id] or store:flag("shadow.snag_" .. key)) and "snagged" or (store:flag("shadow.ko_" .. key) or store:flag("shadow.gone_" .. key)) and "met"
          if state and (not best or state == "purified" or best.state == "met") then best = { state = state } end
        end
      end
    end)
  end
  if best then
    local B = Memo2.BOX or { x = 40 }
    local th = ui:lineHeight(1)
    ui:text(1, "SHADOW: " .. M.WORDS[best.state], B.x, 100 + 3 * (th + 2), { color = M.MARK[best.state] })
  end
end

-- ---- the record: Shadow POKeMON met in battle, every species owned ---------------------------------
function M.install()
  pcall(function() require("src.colosseum.field.SnagDetail95").install() end) -- r95: the save's Shadow record (floor met / snagged in)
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
  for _, m in ipairs(M.members(st)) do if m.species and not Memo2.isEgg(m) and Memo2.meet(m.species, true) then new = true end end -- dexw1: (an egg is not known before it hatches)
  if new or Memo2.dirty then -- dexw1: (+ one only seen in the field)
    M.stats.owned = M.stats.owned + 1; Memo2.dirty = false; Memo2.save() end
end

return M
