-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 31: the RESEARCH BOARD panel (was a line in the talk box). Opened at PROF. HALDANE's chalkboard
-- (quests/research.lua `board`: p.researchBoard()) - a modal panel (plus/ui/PlusPanels) over the field:
--   * TODAY (the three daily tasks) and LONG-FORM (six), each row: the task, a progress bar + n / need, its reward, and a
--     CLAIM button when it is done and not yet claimed (CLAIMED when it is);
--   * the time left until the board rotates (DAYNIGHT's game day: NORMAL = game minutes to midnight / RATE, REAL CLOCK = to
--     local midnight), LEADS and BP;
--   * CLAIM ALL and CLOSE buttons.
-- Pad: dpad / stick up-down = row, A = claim the row (or press the button), X = CLAIM ALL, B = close. Keyboard: arrows / WS,
-- Enter = A, Tab = CLAIM ALL, Esc = B. Touch / click: a row's CLAIM, CLAIM ALL, CLOSE (x), a row to select it.
-- Claims run Research.claim (BP into the Hall's points, leads counted) + the item into the bag (the field shop), a banner.

local R = require("src.colosseum.plus.research.Research")
local Panels = require("src.colosseum.plus.ui.PlusPanels")

local M = {}
M.id = "research_board"
M.stats = { opened = 0, claimed = 0, claimAll = 0, closed = 0 }
M.st = nil -- { store, f, sel, rects, t }

-- ---- pure helpers ----------------------------------------------------------------------------------------------------------
-- seconds until the board rotates (DayClock); nil when unknown
function M.secondsLeft()
  if M.forceLeft then return M.forceLeft end
  local ok, DC = pcall(require, "src.colosseum.plus.daynight.DayClock")
  if not (ok and type(DC) == "table") then return nil end
  local okM, mode = pcall(DC.mode)
  if okM and mode == "real" then
    local t = os.date("*t")
    return (23 - t.hour) * 3600 + (59 - t.min) * 60 + (60 - (t.sec or 0))
  end
  local c = DC.store and DC.rec and DC.rec(DC.store)
  if not c then return nil end
  local gameMin = 1440 - (c.t % 1440)
  return math.floor(gameMin * 60 / (DC.RATE or 8))
end
function M.fmtLeft(s)
  if not s then return "--:--" end
  s = math.max(0, math.floor(s))
  local h, m, sec = math.floor(s / 3600), math.floor(s / 60) % 60, s % 60
  if h > 0 then return ("%d:%02d:%02d"):format(h, m, sec) end
  return ("%d:%02d"):format(m, sec)
end
-- a reward as text (itemName(id) -> name)
function M.rewardText(r, itemName)
  r = r or {}
  local parts = {}
  if r.bp then parts[#parts + 1] = r.bp .. " BP" end
  if r.item then parts[#parts + 1] = ((itemName and itemName(r.item)) or ("item " .. r.item)) .. ((r.n or 1) > 1 and (" x" .. r.n) or "") end
  if r.lead then parts[#parts + 1] = r.lead .. (r.lead > 1 and " LEADS" or " LEAD") end
  return table.concat(parts, " + ")
end
-- the rows: { task, kind, n, need, done, claimed }
function M.rows(store)
  local today, d = R.today(store)
  local out = {}
  for _, t in ipairs(today) do out[#out + 1] = { task = t, kind = "daily", n = R.count(store, t), need = t.n, done = R.isDone(store, t, d), claimed = R.isClaimed(store, t, d) } end
  for _, t in ipairs(R.LONG) do out[#out + 1] = { task = t, kind = "long", n = R.count(store, t), need = t.n, done = R.isDone(store, t, d), claimed = R.isClaimed(store, t, d) } end
  return out, d
end

-- ---- claiming -----------------------------------------------------------------------------------------------------------
local function shopOf(f) return f and f.scripts and f.scripts.shop end
local function itemNameFn(f)
  local shop = shopOf(f)
  return function(id) local ok, n = pcall(function() return shop and shop:itemName(id) end); return ok and n and tostring(n) or nil end
end
local SNDK = { [0x44] = "open", [0x45] = "close", [0x41] = "cursor", [0x47] = "refuse", [0x3CA] = "decide" }
local function sound(f, id) pcall(function() require("src.colosseum.plus.outpost.OutpostSkin").sound(f, SNDK[id] or id) end) end -- legends32: the front end's menu sounds (OutpostSkin.SND)

function M.claimRow(row)
  local st = M.st
  if not (st and row and row.done and not row.claimed) then return false end
  local r = R.claim(st.store, row.task.id)
  if not r then return false end
  local shop = shopOf(st.f)
  if r.item and shop then shop:add(r.item, r.n or 1) end
  st.store.dirty = true
  M.stats.claimed = M.stats.claimed + 1
  R.pop("CLAIMED: " .. M.rewardText(r, itemNameFn(st.f)), "done")
  sound(st.f, 0x3CA)
  return true
end
function M.claimAll()
  local st = M.st
  if not st then return 0 end
  local n = 0
  for _, row in ipairs(M.rows(st.store)) do if M.claimRow(row) then n = n + 1 end end
  if n > 0 then M.stats.claimAll = M.stats.claimAll + 1 else sound(st.f, 0x47) end
  return n
end

-- ---- open / close ---------------------------------------------------------------------------------------------------------
function M.open(store, f)
  M.st = { store = store, f = f, sel = 1, rects = {}, t = 0 }
  M.stats.opened = M.stats.opened + 1
  sound(f, 0x44)
end
function M.close()
  if M.st then M.stats.closed = M.stats.closed + 1; sound(M.st.f, 0x45) end
  M.st = nil
end
function M.isOpen() return M.st ~= nil end

function M.act(a)
  local st = M.st
  if not st then return end
  local rows = M.rows(st.store)
  if a == "up" then st.sel = (st.sel - 2) % #rows + 1; sound(st.f, 0x41)
  elseif a == "down" then st.sel = st.sel % #rows + 1; sound(st.f, 0x41)
  elseif a == "a" then if not M.claimRow(rows[st.sel]) then sound(st.f, 0x47) end
  elseif a == "x" then M.claimAll()
  elseif a == "b" or a == "start" then M.close() end
end
function M.touch(x, y)
  local st = M.st
  if not st then return end
  local rc = st.rects
  if Panels.inside(rc.close, x, y) then M.close(); return end
  if Panels.inside(rc.all, x, y) then M.claimAll(); return end
  local rows = M.rows(st.store)
  for i, r in pairs(rc.claim or {}) do if Panels.inside(r, x, y) then st.sel = i; M.claimRow(rows[i]); return end end
  for i, r in pairs(rc.row or {}) do if Panels.inside(r, x, y) then st.sel = i; return end end
  if not Panels.inside(rc.panel, x, y) then M.close() end -- a tap outside the board closes it
end

-- ---- drawing (legends32: BUILD r3's game-styled kit, outpost/OutpostSkin - the disc's window box, striped header, cards,
-- selection outline, pointing hand and menu font by reference; the same ids / colours as the BUILD and SUMMON panels) ----
local function Sk() return require("src.colosseum.plus.outpost.OutpostSkin") end
M.BAR = { daily = { 0.42, 0.78, 1, 1 }, long = { 1, 0.7, 0.3, 1 }, done = { 0.45, 1, 0.45, 1 }, back = { 0.04, 0.07, 0.08, 0.9 } }

function M.draw(s, f, L)
  local st = M.st
  if not st then return end
  local K = Sk()
  local g = love.graphics
  local dt = (love.timer and love.timer.getDelta and love.timer.getDelta()) or 0.016
  st.t = st.t + dt
  local rows, d = M.rows(st.store)
  if st.sel > #rows then st.sel = 1 end
  local vx, vy, vw, vh
  if L and L.view then vx, vy, vw, vh = K.safe(L, 8) else vx, vy = 8, 8; vw, vh = g.getWidth() - 16, g.getHeight() - 16 end
  local pw, ph = math.min(vw, 680), math.min(vh, 510)
  local sc = math.min(pw / 680, ph / 510)
  local off = K.slide(st.t, 40)
  local px, py = vx + (vw - pw) / 2, vy + (vh - ph) / 2 + off
  local rc = { claim = {}, row = {} }
  st.rects = rc
  rc.panel = { px, py, pw, ph }
  g.setColor(0, 0, 0, 0.45); g.rectangle("fill", L and L.view.x or 0, L and L.view.y or 0, L and L.view.w or g.getWidth(), L and L.view.h or g.getHeight()); g.setColor(1, 1, 1, 1)
  K.window(f, px, py, pw, ph, st.t)
  local hh = 34 * sc
  K.header(f, px + 10 * sc, py + 10 * sc, pw - 20 * sc, hh, "RESEARCH BOARD", sc) -- (the kit insets the title past the header art's swoosh)
  -- the x (close) on the header's right
  local cs = 26 * sc
  rc.close = { px + pw - 20 * sc - cs, py + 10 * sc + (hh - cs) / 2, cs, cs }
  K.button(f, rc.close[1], rc.close[2], cs, cs, "x", sc * 0.9, false, false)
  local info = ("DAY %d    NEW TASKS IN %s    LEADS %d    BP %d"):format(d, M.fmtLeft(M.secondsLeft()), tonumber(st.store:var("research.leads")) or 0, tonumber(st.store:var("bt.bp")) or 0)
  K.text(f, info, px + 20 * sc, py + 16 * sc + hh, { color = K.COL.dim, scale = sc * 0.82 })
  -- the rows as cards
  local x0, x1 = px + 18 * sc, px + pw - 18 * sc
  local y = py + 40 * sc + hh
  local rowH, gap = 36 * sc, 3 * sc
  local btnW = 84 * sc
  local textW = (x1 - x0) * 0.5
  local barX = x0 + textW + 6 * sc
  local barW = (x1 - btnW - 12 * sc) - barX - 44 * sc
  local itemName = itemNameFn(f)
  local lastKind
  local selRect
  for i, row in ipairs(rows) do
    if row.kind ~= lastKind then
      lastKind = row.kind
      K.text(f, row.kind == "daily" and "TODAY" or "LONG-FORM", x0, y, { color = K.COL.gold, scale = sc * 0.9 })
      y = y + K.lineH(f, sc * 0.9) + 2 * sc
    end
    local r = { x0, y, x1 - x0, rowH }
    rc.row[i] = r
    K.card(f, r[1], r[2], r[3], r[4], false, row.claimed)
    if i == st.sel then selRect = r end
    K.text(f, row.task.text, x0 + 12 * sc, y + 5 * sc, { color = row.claimed and K.COL.dim or K.COL.text, scale = sc * 0.8, w = textW - 10 * sc, fit = true })
    K.text(f, "REWARD  " .. M.rewardText(row.task.reward, itemName), x0 + 12 * sc, y + 5 * sc + K.lineH(f, sc * 0.8), { color = K.COL.gold, scale = sc * 0.66, w = textW - 10 * sc, fit = true })
    -- the progress bar
    local frac = math.min(1, row.n / math.max(1, row.need))
    local bh = 9 * sc
    local by = y + (rowH - bh) / 2
    g.setColor(M.BAR.back); g.rectangle("fill", barX, by, barW, bh, 3, 3)
    g.setColor(row.done and M.BAR.done or (row.kind == "daily" and M.BAR.daily or M.BAR.long)); if frac > 0 then g.rectangle("fill", barX, by, barW * frac, bh, 3, 3) end
    g.setColor(K.COL.edge); g.setLineWidth(1); g.rectangle("line", barX, by, barW, bh, 3, 3); g.setColor(1, 1, 1, 1)
    K.text(f, ("%d/%d"):format(row.n, row.need), barX + barW + 6 * sc, by - 3 * sc, { scale = sc * 0.72 })
    -- CLAIM / CLAIMED / %
    local bx, bty, bth = x1 - btnW - 6 * sc, y + 4 * sc, rowH - 8 * sc
    if row.claimed then K.text(f, "CLAIMED", bx, bty + (bth - K.lineH(f, sc * 0.72)) / 2, { scale = sc * 0.72, align = "center", w = btnW, color = K.COL.dim })
    elseif row.done then rc.claim[i] = K.button(f, bx, bty, btnW, bth, "CLAIM", sc * 0.8, i == st.sel, false)
    else K.text(f, ("%d%%"):format(math.floor(frac * 100)), bx, bty + (bth - K.lineH(f, sc * 0.72)) / 2, { scale = sc * 0.72, align = "center", w = btnW, color = K.COL.dim }) end
    y = y + rowH + gap
  end
  if selRect then
    K.outline(f, selRect[1] - 2, selRect[2] - 2, selRect[3] + 4, selRect[4] + 4)
    K.hand(f, selRect[1] - 2, selRect[2] + selRect[4] / 2, sc)
  end
  -- footer: CLAIM ALL + the controls
  local any = false
  for _, row in ipairs(rows) do if row.done and not row.claimed then any = true end end
  local aw, ah = 140 * sc, 28 * sc
  rc.all = K.button(f, x1 - aw, py + ph - ah - 12 * sc, aw, ah, "CLAIM ALL", sc * 0.85, any, not any)
  K.text(f, "A claim    X / Tab claim all    B close", x0, py + ph - 12 * sc - ah / 2 - K.lineH(f, sc * 0.7) / 2, { color = K.COL.dim, scale = sc * 0.7 })
end
Panels.register({ id = M.id, isOpen = M.isOpen, act = M.act, touch = M.touch, draw = M.draw })
return M
