-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ JOURNAL (foundation round 2): a JOURNAL entry on the P*DA, in a
-- COLOSSEUM+ run only (docs/colosseum/COLOSSEUM_PLUS.md section 5).
--
-- The entry: FieldPdaScreen.rows is wrapped (as the online layer does for
-- LINK) - JOURNAL goes in before Cancel, in the disc's entry layout, with its
-- label and description through the field's GameWindows label table. A on it
-- opens the journal page, drawn over the P*DA in the P*DA's own look: its
-- backdrop and scan lines, its title bar (window 0x71) titled JOURNAL, the
-- game's font. COLOSSEUM+'s own layout: tabs MAIN / SIDE / BOARD, the quests
-- on the left (state mark), the chosen quest on the right (giver, place, the
-- steps ticked from + flags, the hint).
--
-- Input: up / down choose, left / right (or Q / E, LB / RB via the pad map)
-- change tab, A tracks the quest (one tracked quest; + var plus.tracked), B /
-- Esc back to the P*DA. Touch: a tap on a row chooses it.

local Content = require("src.colosseum.plus.PlusContent")

local M = {}
M.ROW_M, M.DESC_M = 990101, 990102 -- the entry's label / description ids (not disc message ids)
M.TABS = { "MAIN", "SIDE", "BOARD", "LIGHT", "ERAS", "LORE", "BADGES" } -- round 7: BADGES (16.1 G8)
table.insert(M.TABS, #M.TABS, "SKY") -- weather2: the SKY tab (the weather forecast: plus/weather/Weather2.drawJournal), before BADGES
table.insert(M.TABS, #M.TABS - 1, "WORLD") -- daynight1: the WORLD tab (the clock, shop hours, Cipher raids, roaming Shadows: plus/daynight/DayNight.drawJournal), before SKY (weather2 keeps SKY right before BADGES)
M.TAB_TYPE = { MAIN = "main", SIDE = "side", BOARD = "board" }
-- round 3: tabs for systems that come after the base story (placeholders: a line, no entries)
M.PLACEHOLDER = { LIGHT = "tab_light", ERAS = "tab_eras", LORE = "tab_lore" }
do local at = #M.TABS; for i, n in ipairs(M.TABS) do if n == "WORLD" then at = i end end; table.insert(M.TABS, at, "TOMES") end -- summon1: the TOMES tab (summon2: every tome owned / unknown, tiers, the summoning log: plus/summon/SummonField.drawJournal), before WORLD
do local at = #M.TABS; for i, n in ipairs(M.TABS) do if n == "SIGNAL" or n == "TOMES" then at = i end end; table.insert(M.TABS, at, "OUTPOST") end -- coordinator 2026-12-22: also anchor on TOMES (summon2 renamed SIGNAL) so SKY stays right before BADGES -- build2: the OUTPOST tab (builder level, missions: plus/outpost/OutpostProgress.drawJournal), before SIGNAL
do local at = #M.TABS; for i, n in ipairs(M.TABS) do if n == "OUTPOST" then at = i end end; table.insert(M.TABS, at, "RESEARCH") end -- legends30: the RESEARCH tab (FIELD RESEARCH: plus/research/Research.drawJournal), before OUTPOST
M.stats = { opened = 0, tracked = 0, rowsAdded = 0 }
M.PANEL_BOTTOM = 428 -- the right panel's last line (640 x 480 layout; the key legend is at 440)

-- ---- the entries (pure: tests) ------------------------------------------------------------------
local function line(c, ns, key)
  if not key then return nil end
  local s = Content.text(c, ns, key, "en")
  if type(s) == "table" then s = table.concat(s, " ") end
  return s
end

-- round 3: the + people of a quest (overlay / + room NPCs whose script or trainer is the quest's)
function M.people(c, qid)
  local out = {}
  local function scan(room, set)
    for _, e in ipairs(set and set.npcs or {}) do
      local ns = (e.talk or e.trainer or ""):match("^([^%.]+)%.")
      if ns == qid then out[#out + 1] = { id = e.id, room = room, e = e, name = e.name and line(c, nil, e.name) or e.id } end
    end
  end
  local rooms = {}
  for room in pairs(c.overlays or {}) do rooms[#rooms + 1] = room end
  for room in pairs(c.rooms or {}) do rooms[#rooms + 1] = room end
  table.sort(rooms)
  for _, room in ipairs(rooms) do scan(room, (c.overlays or {})[room] or (c.rooms or {})[room]) end
  return out
end

-- cpqflow2: a quest with `journal = cond` is listed (journal, counts, map) only while cond holds - the TEST quest's
-- { dev = true }. Without an app context (tests, old callers) the gate holds only for a { dev = true } cond on a non-dev run.
function M.listable(q, ctx)
  local g = q and q.journal
  if g == nil then return true end
  if ctx and ctx.cond then return ctx.cond(g) and true or false end
  local okC, Cond = pcall(require, "src.colosseum.plus.PlusCond")
  if okC and Cond.test then local okT, v = pcall(Cond.test, g, ctx or {}); if okT then return v and true or false end end
  return false
end

-- the quests on tab `tab` that the player knows of (a state set), sorted: active first, then by title.
-- round 3: ctx (the app; optional in tests) = { cond = fn(cond) -> bool, why = fn(cond) -> text|nil,
-- status = fn(person) -> text }: a quest with `offer` is listed before it starts (state "offered",
-- or "locked" with the reason), and each quest lists its people and where / why they are absent
function M.entries(c, store, tab, ctx)
  local want = M.TAB_TYPE[tab]
  local out = {}
  if not want then return out end
  local tracked = store:var("plus.tracked")
  for id, q in pairs(c.quests or {}) do
    local qtype = q.type or "side"
    local st = store:quest(id)
    if not st and q.offer then
      if ctx and ctx.heard and not ctx.heard(id) then -- cpqflow1: not given yet (no mail arrived, its person not talked to): not listed (ux/QuestGivers)
      elseif ctx and ctx.cond then st = ctx.cond(q.offer) and "offered" or "locked" else st = "offered" end
    end
    if st and not M.listable(q, ctx) then st = nil end -- cpqflow2: a quest's own `journal` gate (TEST quests: developer installs only)
    if qtype == want and st then
      local steps = {}
      for _, s in ipairs(q.steps or {}) do
        local done = s.flag and store:flag(id .. "." .. s.flag) or false
        if st == "done" then done = true end
        steps[#steps + 1] = { text = line(c, id, s.text) or s.id, title = line(c, id, s.title), done = done,
          line = line(c, id, s.text) or line(c, id, s.title) } -- cpqflow2: the step's own line (the tracker's callout says the same)
      end
      local giver
      local sp = q.giver and q.speakers and q.speakers[q.giver]
      if sp and sp.name then giver = line(c, id, sp.name) end
      local hintKey = st == "done" and (q.doneHint or "quest_done") or ((st == "offered" or st == "locked") and q.offerHint) or q.hint
      local people = {}
      for _, pp in ipairs(M.people(c, id)) do
        people[#people + 1] = { id = pp.id, name = pp.name, room = pp.room, status = ctx and ctx.status and ctx.status(pp) or nil }
      end
      out[#out + 1] = { id = id, title = q.title or id, state = st, steps = steps, giver = giver or q.giver,
        place = (q.where and q.where.label and line(c, id, q.where.label)) or q.place, hint = line(c, id, hintKey), tracked = tracked == id,
        people = people, locked = st == "locked" and ctx and ctx.why and ctx.why(q.offer) or nil, where = q.where }
    end
  end
  table.sort(out, function(a, b)
    if (a.state == "done") ~= (b.state == "done") then return a.state ~= "done" end
    return a.title < b.title
  end)
  return out
end

-- cpqflow1 (user 2026-12-27: "In a journal separate main quests and side quests"): each tab keeps its own type (entries()
-- lists only quests whose type is the tab's - never mixed), its own colour (MAIN amber, SIDE sky blue: tab label, a band
-- with the tab's header under the tabs, rows, the chosen quest's title) and its counts in the label: "MAIN done/known".
M.TYPE_COL = { main = { 1, 0.70, 0.18 }, side = { 0.36, 0.80, 1 } }
M.COUNT_EVERY = 0.5 -- seconds between recounts (the draw asks every frame)

-- the done / known counts of a tab's quests (known = listed: started, or given and offered / locked) - pure, no people scan
function M.counts(c, store, ctx)
  local out = { main = { done = 0, known = 0 }, side = { done = 0, known = 0 } }
  for id, q in pairs(c.quests or {}) do
    local t = out[q.type or "side"]
    if t then
      local st = store:quest(id)
      if not st and q.offer and not (ctx and ctx.heard and not ctx.heard(id)) then st = "offered" end
      if st and not M.listable(q, ctx) then st = nil end -- cpqflow2
      if st then t.known = t.known + 1; if st == "done" then t.done = t.done + 1 end end
    end
  end
  return out
end

-- the tab bar's labels: MAIN / SIDE with their counts, the others as they are (cached COUNT_EVERY seconds)
function M.tabLabels(c, store, ctx)
  local now = (love and love.timer and love.timer.getTime and love.timer.getTime()) or os.clock()
  local cc = M._countCache
  if not cc or cc.c ~= c or cc.store ~= store or now - cc.t > M.COUNT_EVERY then
    cc = { c = c, store = store, t = now, n = M.counts(c, store, ctx) }
    M._countCache = cc
  end
  local out = {}
  for name, ty in pairs(M.TAB_TYPE) do
    local n = cc.n[ty]
    if n then out[name] = ("%s %d/%d"):format(name, n.done, n.known) end
  end
  return out
end

-- round 3: the app's context for entries(): conditions through PlusField, people's status
function M.ctx(session, f)
  local pf = session and session.field
  if not pf then return nil end
  f = f or pf:field()
  local c = session.watcher.content
  local function roomName(room)
    for _, q in pairs(c.quests or {}) do
      if q.where and q.where.room == room and q.where.label then return line(c, q.id, q.where.label) end
    end
    return (c.rooms and c.rooms[room] and c.rooms[room].title) or room -- cpqflow1: a + room's title, never its raw id ("in plus:sq15_wing" in run b)
  end
  return {
    heard = function(qid) return require("src.colosseum.plus.ux.QuestGivers").heard(session.store, c, qid) end, -- cpqflow1
    cond = function(cnd) return pf:cond(cnd, f) end,
    why = function(cnd) return pf:condWhy(cnd, f) end,
    status = function(pp)
      local here = f and f.rec and f.rec.name == pp.room
      if here then
        local w = pf.why and pf.why[pp.id]
        if w == "shown" then return "here" end
        return w or "here (not placed yet)"
      end
      local why = pf:condWhy(pp.e.when, f)
      if why then return "absent: " .. why end
      local tr = pp.e.trainer and c.trainers[pp.e.trainer]
      local ns = pp.e.trainer and pp.e.trainer:match("^([^%.]+)")
      if tr and ns and session.store:flag(ns .. ".beat_" .. tr.id) then return "beaten - in " .. tostring(roomName(pp.room)) end
      return "in " .. tostring(roomName(pp.room))
    end,
  }
end

-- ---- the P*DA entry -------------------------------------------------------------------------------
local function active()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  return B and B.active
end

function M.installRows()
  local okP, PdaS = pcall(require, "src.colosseum.field.FieldPdaScreen")
  if not okP or type(PdaS) ~= "table" or PdaS._plusJournal then return end
  local orig = PdaS.rows
  if type(orig) ~= "function" then return end
  PdaS._plusJournal = orig
  PdaS.DESC = PdaS.DESC or {}
  PdaS.DESC[M.ROW_M] = M.DESC_M
  PdaS.rows = function(W, flags, ...)
    local out = orig(W, flags, ...)
    if active() then pcall(M.addRow, out, PdaS) end
    return out
  end
end

function M.addRow(out, PdaS)
  if type(out) ~= "table" or #out == 0 then return end
  for _, r in ipairs(out) do if r.m == M.ROW_M then return end end
  local cancelIx = #out
  for i, r in ipairs(out) do if r.m == PdaS.CANCEL then cancelIx = i end end
  local gap = 56
  if #out >= 2 then gap = math.max(20, (out[#out].base or 0) - (out[#out - 1].base or 0)) end
  local cancel = out[cancelIx]
  table.insert(out, cancelIx, { el = cancel.el, m = M.ROW_M, plusJournal = true })
  for k = cancelIx, #out do
    local r = out[k]
    r.base = (k == cancelIx) and cancel.base or (out[k - 1].base + gap)
    r.y = r.base - (PdaS.LIFT or 6)
    r.slot = k
  end
  M.stats.rowsAdded = M.stats.rowsAdded + 1
end

-- the field's labels for the two ids, and the bag's keys (per field)
function M.attach(session, f)
  if not f or session.journalField == f then return end
  local okW, GW = pcall(require, "src.colosseum.field.GameWindows")
  local W = okW and GW.get(f) or nil
  local c = function() return session.watcher.content end
  if W and not W._plusJournal then
    W._plusJournal = true
    local orig = W.label
    W.label = function(w, id, ...)
      if id == M.ROW_M then return line(c(), "plus", "journal") or "JOURNAL" end
      if id == M.DESC_M then return line(c(), "plus", "journal_desc") or "HEART OF ORRE quests." end -- cprename1
      return orig(w, id, ...)
    end
  end
  local bag = f.bag
  if bag and not bag._plusJournal then
    bag._plusJournal = true
    local origKey = bag.keypressed
    bag.keypressed = function(b, key, ...)
      local u = b.ui
      local ps = u and u.kind == "pda" and u.pda
      if ps and u.plusJournal then return M.key(session, u, key) end
      if ps and ps.phase == "page" and not u.page and (key == "return" or key == "space" or key == "z" or key == "kpenter") then
        local sel = u.sel or ps.sel
        local r = ps.rows and ps.rows[sel or 0]
        if r and r.m == M.ROW_M then
          ps.sel = sel
          local tab = 1
          for i, name in ipairs(M.TABS) do if #M.entries(c(), session.store, name) > 0 then tab = i; break end end
          u.plusJournal = { tab = tab, sel = 1, t0 = love.timer.getTime() }
          M.stats.opened = M.stats.opened + 1
          return true
        end
      end
      return origKey(b, key, ...)
    end
  end
  if W and W._plusJournal and bag and bag._plusJournal then session.journalField = f end
  pcall(function() require("src.colosseum.front.PlusMenu11").ensurePda() end) -- front r11: the P*DA's rows closed up to fit above its text line (JOURNAL + LINK)
end

function M.key(session, u, key)
  local j = u.plusJournal
  local c, store = session.watcher.content, session.store
  local list = M.entries(c, store, M.TABS[j.tab], M.ctx(session))
  if key == "escape" or key == "backspace" or key == "x" then u.plusJournal = nil
  elseif key == "up" or key == "w" then if #list > 0 then j.sel = (j.sel - 2) % #list + 1 end
  elseif key == "down" or key == "s" then if #list > 0 then j.sel = j.sel % #list + 1 end
  elseif key == "left" or key == "a" or key == "q" or key == "pageup" or key == "leftshoulder" then j.tab = (j.tab - 2) % #M.TABS + 1; j.sel = 1
  elseif key == "right" or key == "d" or key == "e" or key == "pagedown" or key == "tab" or key == "rightshoulder" then j.tab = j.tab % #M.TABS + 1; j.sel = 1
  elseif key == "return" or key == "space" or key == "z" or key == "kpenter" then
    local q = list[j.sel]
    if q and q.state ~= "locked" then
      store:setVar("plus.tracked", (store:var("plus.tracked") ~= q.id) and q.id or nil)
      M.stats.tracked = M.stats.tracked + 1
    end
  end
  return true
end

-- round 7: the BADGES tab's lines (pure: tests) - { { text, kind = "badge" | "hm" | "note", on } }
function M.badgeLines(session, party)
  local c, store = session.watcher.content, session.store
  local Core = require("src.colosseum.plus.hm.HmCore")
  local st = Core.status(store, c, party)
  local out = {}
  local names = {}
  for _, g in pairs(c.gyms or {}) do names[g.order] = { badge = g.badge and line(c, nil, g.badge.name), gym = g.title, type = g.type } end
  for n = 1, Core.BADGES do
    local b = st.badges[n]
    local nm = names[n]
    local label = nm and nm.badge or ("BADGE " .. n)
    out[#out + 1] = { kind = "badge", on = b.got, text = ("%d  %s"):format(n, nm and label or "?"), gymType = nm and nm.type }
  end
  for _, h in ipairs(st.hms) do
    local title = line(c, "hm", h.def.title) or h.id
    local note = not h.owned and "not yet" or (h.usable and tostring(h.who) or (h.badge and "teach it" or ("needs badge " .. h.def.badge)))
    out[#out + 1] = { kind = "hm", on = h.owned, text = ("%s  %s"):format(title, note) }
  end
  if Core.badgeCount(store) == 0 then out[#out + 1] = { kind = "note", text = line(c, "hm", "badges_none") or "" } end
  return out
end

function M.drawBadges(session, f, ui, a, th)
  local shop = f and f.scripts and f.scripts.shop
  local party = shop and shop.st and shop.st.party or {}
  local lines = M.badgeLines(session, party)
  local GREEN, WHITE, DIM, GOLD = { 0.12, 0.94, 0, a }, { 1, 1, 1, a }, { 0.65, 0.75, 0.68, a }, { 1, 0.86, 0.35, a }
  local y, x = 150, 42
  local col2 = false
  -- round 8: the HM column wraps inside its own width (round 7's "ROCK SMASH: field use: <name>" ran
  -- past the P*DA panel); a second line is indented under the first, the badge column keeps its rows
  local COL2_X, COL2_W = 300, 300
  local bottom = 150
  for _, l in ipairs(lines) do
    if l.kind == "hm" and not col2 then col2 = true; x, y = COL2_X, 150 end
    if l.kind == "note" then
      local yy = math.max(392, bottom + 6)
      for _, s in ipairs(ui:wrap(1, l.text, 560) or { l.text }) do ui:text(1, s, 42, yy, { color = DIM }); yy = yy + th + 2 end
    elseif l.kind == "hm" then
      local col = l.on and GREEN or DIM
      local parts = ui:wrap(1, (l.on and "* " or "- ") .. l.text, COL2_W) or { l.text }
      for i, s in ipairs(parts) do ui:text(1, (i > 1 and "   " or "") .. s, x, y, { color = col }); y = y + th + (i < #parts and 1 or 5) end
      bottom = math.max(bottom, y)
    else
      ui:text(1, (l.on and "* " or "- ") .. l.text, x, y, { color = l.on and GOLD or DIM })
      y = y + th + 8
      bottom = math.max(bottom, y)
    end
  end
end

-- ---- drawing (after the field: over the P*DA) ---------------------------------------------------------
function M.draw(session, f, L)
  local u = f and f.bag and f.bag.ui
  local j = u and u.kind == "pda" and u.plusJournal
  if not j then return end
  local g = love.graphics
  local okU, GameUi = pcall(require, "src.colosseum.field.GameUi")
  local ui = okU and GameUi.get(f)
  local W = require("src.colosseum.field.GameWindows").get(f)
  local PdaS = require("src.colosseum.field.FieldPdaScreen")
  local c, store = session.watcher.content, session.store
  local list = M.entries(c, store, M.TABS[j.tab], M.ctx(session, f))
  if j.sel > #list then j.sel = math.max(1, #list) end
  local a = math.min(1, (love.timer.getTime() - (j.t0 or 0)) / 0.15)
  g.push("all")
  g.origin()
  local v = L.view
  local bd = PdaS.BACKDROP
  g.setColor(bd[1], bd[2], bd[3], 1)
  g.rectangle("fill", v.x, v.y, v.w, v.h)
  g.pop()
  if not (ui and W) then
    -- no game art (an old cache): plain text
    local fnt = f:font(16 * L.u)
    g.setFont(fnt)
    g.setColor(0.2, 1, 0.2, 1); g.print("JOURNAL  " .. M.TABS[j.tab], v.x + 20, v.y + 20)
    for i, q in ipairs(list) do g.setColor(1, 1, 1, i == j.sel and 1 or 0.7); g.print(q.title, v.x + 20, v.y + 40 + i * fnt:getHeight()) end
    g.setColor(1, 1, 1, 1)
    return
  end
  ui:begin(L)
  -- scan lines (the P*DA's)
  g.setColor(0, 0, 0, PdaS.SCAN * 4 * a)
  for y = 0, 479, 4 do g.rectangle("fill", -2000, y, 4640, 1) end
  -- the title bar (window 0x71), titled JOURNAL
  local o = { skip = {}, els = {}, win = require("src.colosseum.field.GameWindows").newObj(0, 0) }
  o.win.a = 255 * a
  for kk in pairs(PdaS.HIDE_TOP or {}) do o.skip[kk] = true end -- (X / Search: as on the P*DA's main page)
  for _, el in ipairs(W:elements(PdaS.TOP)) do
    if el.e.s and el.e.s > 0 then
      local s = PdaS.fitSprite(W, ui, PdaS.TOP, el.e.s)
      if s ~= el.e.s then local ob = require("src.colosseum.field.GameWindows").newObj(el.e.x, el.e.y); ob.sprite = s; o.els[el.i] = ob end
    end
  end
  local title = line(c, "plus", "journal") or "JOURNAL"
  o.label = function(el)
    if el.e.m == 0 and el.e.s == 0 and el.e.h > 0 and el.e.h < 40 then return title, PdaS.TITLE_COLOR, 1, "left" end
    if el.e.m and el.e.m > 0 and not o.skip[el.i] then return W:label(el.e.m, ui, PdaS.FONT_LABEL), PdaS.WHITE, PdaS.FONT_LABEL, "left" end -- front r11: the skipped X / "Search" stay hidden (as the P*DA's main page: the journal has no search)
  end
  pcall(W.drawWindow, W, ui, PdaS.TOP, o)
  local GREEN, WHITE, DIM, GOLD = { 0.12, 0.94, 0, a }, { 1, 1, 1, a }, { 0.65, 0.75, 0.68, a }, { 1, 0.86, 0.35, a }
  local th = ui:lineHeight(1)
  -- tabs
  local tx = 42
  local labels = M.tabLabels(c, store, M.ctx(session, f)) -- cpqflow1: MAIN / SIDE carry their counts ("MAIN 3/12") and their own colour
  local gap = 22; do local sw = 0; for _, n in ipairs(M.TABS) do sw = sw + ui:textWidth(1, labels[n] or n) end; if 42 + sw + 22 * (#M.TABS - 1) > 608 then gap = math.max(8, math.floor((608 - 42 - sw) / (#M.TABS - 1))) end end -- weather2: 8 tabs fit the bar
  local tsc = 1; do local sw = 0; for _, n in ipairs(M.TABS) do sw = sw + ui:textWidth(1, labels[n] or n) end; if 42 + sw + gap * (#M.TABS - 1) > 600 then tsc = math.max(0.4, (590 - 42 - gap * (#M.TABS - 1)) / sw) end end -- daynight1: 9+ tabs - the names shrink to fit the bar (WORLD / SIGNAL ...)
  for i, name in ipairs(M.TABS) do
    local col = i == j.tab and GREEN or DIM
    local tc = M.TYPE_COL[M.TAB_TYPE[name] or ""] -- cpqflow1: MAIN amber / SIDE sky blue, bright when chosen
    if tc then col = i == j.tab and { tc[1], tc[2], tc[3], a } or { tc[1] * 0.6, tc[2] * 0.6, tc[3] * 0.6, a } end
    local lab = labels[name] or name -- cpqflow1
    ui:text(1, lab, tx, 112, { color = col, scale = tsc }) -- daynight1: (scale)
    if i == j.tab then g.setColor(col[1], col[2], col[3], a); g.rectangle("fill", tx, 112 + th + 2, ui:textWidth(1, lab) * tsc, 2) end -- daynight1: (x tsc) -- cpqflow1: (the tab's colour, its label's width)
    tx = tx + ui:textWidth(1, lab) * tsc + gap -- weather2: (was + 22) -- daynight1: (x tsc) -- cpqflow1: (label)
  end
  local tabCol = M.TYPE_COL[M.TAB_TYPE[M.TABS[j.tab]] or ""] -- cpqflow1: the MAIN / SIDE page's band under the tabs + its list marks
  if tabCol then
    g.setColor(tabCol[1], tabCol[2], tabCol[3], 0.16 * a); g.rectangle("fill", 30, 135, 580, math.floor(th * 0.8) + 4)
    g.setColor(tabCol[1], tabCol[2], tabCol[3], 0.9 * a); g.rectangle("fill", 30, 135, 4, math.floor(th * 0.8) + 4)
    local hdr = M.TAB_TYPE[M.TABS[j.tab]] == "main" and (line(c, "plus", "journal_main_hdr") or "MAIN STORY - the road the story takes")
      or (M.TAB_TYPE[M.TABS[j.tab]] == "side" and (line(c, "plus", "journal_side_hdr") or "SIDE QUESTS - optional, at your pace")) or nil
    if hdr then ui:text(1, hdr, 40, 137, { color = { tabCol[1], tabCol[2], tabCol[3], a }, scale = 0.8 }) end
  end
  if M.TABS[j.tab] == "SKY" or M.TABS[j.tab] == "WORLD" then -- weather2: the forecast (plus/weather/Weather2) -- daynight1: + WORLD (plus/daynight/DayNight)
    if M.TABS[j.tab] == "WORLD" then pcall(require("src.colosseum.plus.daynight.DayNight").drawJournal, session, f, ui, a, th) -- daynight1
    else pcall(require("src.colosseum.plus.weather.Weather2").drawJournal, session, f, ui, a, th) end
    ui:text(1, "Left/Right tab   B back", 42, 440, { color = DIM })
    g.setColor(1, 1, 1, 1)
    ui:finish()
    return
  end
  if M.TABS[j.tab] == "LIGHT" then local okL, doneL = pcall(require("src.colosseum.plus.light.LightUi").drawJournal, session, f, ui, a, th); if okL and doneL then g.setColor(1, 1, 1, 1); ui:finish(); return end end -- light1: the LIGHT tab (plus/light/LightUi)
  if M.TABS[j.tab] == "LORE" then local okR, doneR = pcall(require("src.colosseum.plus.road.RoadHm1").drawJournal, session, f, ui, a, th); if okR and doneR then g.setColor(1, 1, 1, 1); ui:finish(); return end end -- roadhm1: the LORE tab's ROAD SECRETS survey (road/RoadHm1)
  if M.TABS[j.tab] == "TOMES" then local okS, doneS = pcall(require("src.colosseum.plus.summon.SummonField").drawJournal, session, f, ui, a, th); if okS and doneS then g.setColor(1, 1, 1, 1); ui:finish(); return end end -- summon1: the TOMES tab (plus/summon)
  if M.TABS[j.tab] == "OUTPOST" then local okO, doneO = pcall(require("src.colosseum.plus.outpost.OutpostProgress").drawJournal, session, f, ui, a, th); if okO and doneO then g.setColor(1, 1, 1, 1); ui:finish(); return end end -- build2: the OUTPOST tab (plus/outpost)
  if M.TABS[j.tab] == "RESEARCH" then local okR2, doneR2 = pcall(require("src.colosseum.plus.research.Research").drawJournal, session, f, ui, a, th); if okR2 and doneR2 then g.setColor(1, 1, 1, 1); ui:finish(); return end end -- legends30: the RESEARCH tab (plus/research)
  -- round 7: the BADGES tab (the badge case + the HMs: owned, badge, who knows the move)
  if M.TABS[j.tab] == "BADGES" then
    pcall(M.drawBadges, session, f, ui, a, th)
    ui:text(1, "Left/Right tab   B back", 42, 440, { color = DIM })
    g.setColor(1, 1, 1, 1)
    ui:finish()
    return
  end
  -- the list
  local y = tabCol and 162 or 150 -- cpqflow1: (below the MAIN / SIDE band)
  local ph = M.PLACEHOLDER[M.TABS[j.tab]]
  if ph then
    for _, l in ipairs(ui:wrap(1, line(c, "plus", ph) or "Nothing here yet.", 560) or {}) do ui:text(1, l, 42, y, { color = DIM }); y = y + th + 2 end
  elseif #list == 0 then ui:text(1, "No entries yet.", 42, y, { color = DIM }) end
  -- coordinator 2026-12-18 (user): the list scrolls with the cursor (rows that fit above the key legend at y 430)
  local rowH = th + 8
  local rows = math.max(1, math.floor((430 - y) / rowH))
  j.top = j.top or 1
  if j.sel < j.top then j.top = j.sel end
  if j.sel > j.top + rows - 1 then j.top = j.sel - rows + 1 end
  j.top = math.max(1, math.min(j.top, math.max(1, #list - rows + 1)))
  if j.top > 1 then ui:text(1, "^", 30, y - rowH + 4, { color = DIM }) end
  for i = j.top, math.min(#list, j.top + rows - 1) do
    local q = list[i]
    local mark = q.state == "done" and "+" or (q.state == "locked" and "x" or (q.state == "offered" and "!" or (q.tracked and ">" or "-")))
    local col = i == j.sel and GREEN or WHITE
    if tabCol and i ~= j.sel then col = q.state == "done" and DIM or { 0.55 + tabCol[1] * 0.45, 0.55 + tabCol[2] * 0.45, 0.55 + tabCol[3] * 0.45, a } end -- cpqflow1: (rows tinted in the tab's colour, done ones dim)
    local t = mark .. " " .. q.title
    while #t > 4 and ui:textWidth(1, t) > 255 do t = t:sub(1, -5) .. ".." end -- round 3: keep clear of the panel
    ui:text(1, t, 42, y, { color = col })
    y = y + rowH
  end
  if j.top + rows - 1 < #list then ui:text(1, "v", 30, y - 4, { color = DIM }) end
  -- the chosen quest
  local q = list[j.sel]
  if q then
    local x, w = 310, 306
    local yy = tabCol and 162 or 150 -- cpqflow1
    local cut = false
    local function para(s, col)
      for _, l in ipairs(ui:wrap(1, s, w) or { s }) do
        -- round 3: the panel stops above the key legend (a long quest shows "...")
        if yy + th > M.PANEL_BOTTOM then
          if not cut then ui:text(1, "...", x, yy - th - 2 + th, { color = DIM }) end
          cut = true
          return
        end
        ui:text(1, l, x, yy, { color = col }); yy = yy + th + 2
      end
    end
    para(q.title, tabCol and { tabCol[1], tabCol[2], tabCol[3], a } or GOLD) -- cpqflow1: (the title in the tab's colour)
    yy = yy + 4
    if q.giver then para("FROM  " .. tostring(q.giver), DIM) end
    if q.place then para("WHERE " .. tostring(q.place), DIM) end
    local stTxt = q.state == "done" and "DONE" or (q.state == "locked" and "NOT YET" or (q.state == "offered" and "NEW" or (q.tracked and "TRACKED" or "ACTIVE")))
    para(stTxt, q.state == "done" and GREEN or WHITE)
    if q.locked then para("(" .. q.locked .. ")", DIM) end
    -- round 3: who belongs to the quest and where they are (or why they are absent) - cpqflow2: now AFTER the steps (run c:
    -- a long "where" line pushed the current step out of the panel)
    local function people()
      if q.people and #q.people > 0 and q.state ~= "locked" then
        yy = yy + 4
        for _, pp in ipairs(q.people) do para(tostring(pp.name) .. ": " .. tostring(pp.status or pp.room), DIM) end
      end
    end
    if q.state == "locked" or q.state == "offered" then people() end -- cpqflow2: (no steps listed: as before)
    yy = yy + 6
    if q.state ~= "locked" and q.state ~= "offered" then
      -- cpqflow2 (real app, run b: every step read "STEP 1 / STEP 2" - most quests have step lines, not titles, so the journal
      -- never said what the tracked-quest callout said): done steps + the current one show their line; later ones stay
      -- "STEP n" (no spoilers)
      local curK
      for k, s in ipairs(q.steps) do if not s.done then curK = k; break end end
      local nDone = 0
      for _, s in ipairs(q.steps) do if s.done then nDone = nDone + 1 end end
      local fold = nDone > 2 and math.max(0, (curK or (#q.steps + 1)) - 2) or 0 -- a long quest: the early done steps fold into one row so the current one stays in the panel
      if fold > 0 then para(("[x] %d steps done"):format(fold), GREEN) end
      for k, s in ipairs(q.steps) do
        if k > fold then
          local lbl = (s.done or k == curK) and (s.line or s.title) or s.title
          para((s.done and "[x] " or "[ ] ") .. tostring(lbl or ("STEP %d"):format(k)), s.done and GREEN or WHITE)
        end
      end -- cpqflow2
      people() -- cpqflow2
    end
    if q.hint then yy = yy + 6; para(q.hint, WHITE) end
  end
  ui:text(1, "Up/Down choose   Left/Right tab   A track   B back", 42, 440, { color = DIM })
  g.setColor(1, 1, 1, 1)
  ui:finish()
end

return M
