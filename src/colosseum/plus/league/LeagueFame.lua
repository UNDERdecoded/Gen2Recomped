-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-LEAGUE-6 (tag "-- league6"): THE HALL OF FAME record, the record viewer and the RETRO RECOMPED credits
-- roll (COLOSSEUM_PLUS.md 50.4 / 50.6 / 50.9). Three script calls (PlusScript's api, one "-- league6" line):
--   p.fameRecord()       the party is registered: the entry is written to the + store (league.fame_count, league.fame_<n>)
--                        and shown like a HALL OF FAME record - each POKeMON in turn on the great screen (its own summary
--                        model, scanned in; name, level, species, OT), then the whole team; A moves on -> the entry's n
--   p.fameView()         the saved entries, newest first (left / right pages, A / B closes) -> false when there are none
--   p.credits()          the RETRO RECOMPED roll (data/credits/roll.lua) and the THANK-YOU cards (data/credits/supporters.lua,
--                        the owner's own names list); hold B / START (or a finger on the screen) skips it - only after the
--                        first full viewing (league.credits_seen)
-- All three are a field panel (ui/PlusPanels: drawn last, takes every key / button / tap while open) and block the script
-- until it closes. Original layout and text only.

local M = {}
M.KEEP = 40          -- entries kept in the save (the count goes on; older entries are dropped)
M.HOLD = 0.8         -- seconds B / START / a finger is held to skip the credits
M.MON_SECS = 3.4     -- a record page per POKeMON (A moves on after M.MON_MIN)
M.MON_MIN = 0.7
M.TEAM_SECS = 6.0
M.SCROLL = 34        -- the roll's speed (px per second at 480 px of view height)
M.stats = { records = 0, views = 0, rolls = 0, skips = 0, renders = 0, fallbacks = 0, pages = 0 }
M.st = nil

local floor, max, min, sin = math.floor, math.max, math.min, math.sin

-- ---- the record in the + store -----------------------------------------------------------------------------------------
local function clean(s) return (tostring(s or "?"):gsub("[|;:%c]", ""):sub(1, 16)) end
function M.encode(e)
  local parts = {}
  for _, m in ipairs(e.mons or {}) do parts[#parts + 1] = ("%d:%d:%d:%s"):format(tonumber(m.species) or 0, tonumber(m.level) or 1, m.shiny and 1 or 0, clean(m.name)) end
  return clean(e.date) .. "|" .. table.concat(parts, ";")
end
function M.decode(s, n)
  if type(s) ~= "string" then return nil end
  local date, rest = s:match("^([^|]*)|(.*)$")
  if not date then return nil end
  local mons = {}
  for chunk in rest:gmatch("[^;]+") do
    local sp, lv, sh, name = chunk:match("^(%d+):(%d+):(%d):(.*)$")
    if sp then mons[#mons + 1] = { species = tonumber(sp), level = tonumber(lv), shiny = sh == "1", name = name } end
  end
  return { n = n, date = date, mons = mons }
end
function M.count(store) return tonumber(store:var("league.fame_count")) or 0 end
function M.entry(store, n) return M.decode(store:var("league.fame_" .. tostring(n)), n) end
-- the newest first: { entry, ... }
function M.entries(store)
  local out, n = {}, M.count(store)
  for i = n, max(1, n - M.KEEP + 1), -1 do local e = M.entry(store, i); if e then out[#out + 1] = e end end
  return out
end
-- write a new entry -> n
function M.record(store, mons, date)
  local n = M.count(store) + 1
  store:setVar("league.fame_" .. n, M.encode({ date = date, mons = mons }))
  store:setVar("league.fame_count", n)
  if n > M.KEEP then store:setVar("league.fame_" .. (n - M.KEEP), nil) end
  M.stats.records = M.stats.records + 1
  return n
end
-- the party as record rows (eggs left out)
function M.partyRows(party)
  local out = {}
  for _, m in ipairs(party or {}) do
    if type(m) == "table" and m.species and not m.egg and not m.isEgg then
      out[#out + 1] = { species = m.species, level = m.level or 1, shiny = m.shiny and true or false, name = m.nick or m.nickname or m.name or ("#" .. tostring(m.species)), pid = m.pid }
      if #out >= 6 then break end
    end
  end
  return out
end

-- ---- the credits' text --------------------------------------------------------------------------------------------------
local function loadData(mod)
  local ok, t = pcall(require, mod)
  return ok and type(t) == "table" and t or {}
end
-- -> the roll's lines { text, style, gap } and its end cards { { lines = { {text, style} }, secs } }
function M.rollData(roll, sup)
  roll = roll or loadData("src.colosseum.plus.data.credits.roll")
  sup = sup or loadData("src.colosseum.plus.data.credits.supporters")
  local lines = {}
  local function add(text, style, gap) lines[#lines + 1] = { text = tostring(text), style = style or "line", gap = gap or 0 } end
  add(roll.title or "RETRO RECOMPED", "title", 0)
  if roll.subtitle then add(roll.subtitle, "head", 6) end
  for _, sct in ipairs(roll.sections or {}) do
    add(sct.head or "", "head", 46)
    for _, l in ipairs(sct.lines or {}) do add(l, "line", 4) end
  end
  for i, l in ipairs(roll.legal or {}) do add(l, "small", i == 1 and 56 or 2) end
  local cards = {}
  local thanks = {}
  for i, l in ipairs(sup.thanks or {}) do thanks[#thanks + 1] = { text = tostring(l), style = i == 1 and "title" or "line" } end
  if #thanks > 0 then cards[#cards + 1] = { lines = thanks, secs = 6 } end
  local per = tonumber(roll.namesPerCard) or 8
  local function names(title, list)
    local k = 1
    while k <= #list do
      local c = { lines = {}, secs = 4 }
      if title then c.lines[1] = { text = tostring(title), style = "head" } end
      for j = k, min(#list, k + per - 1) do c.lines[#c.lines + 1] = { text = tostring(list[j]), style = "line" } end
      cards[#cards + 1] = c
      k = k + per
    end
  end
  if type(sup.names) == "table" and #sup.names > 0 then names(sup.namesTitle or "SUPPORTERS", sup.names) end
  for _, gr in ipairs(type(sup.groups) == "table" and sup.groups or {}) do
    if type(gr) == "table" and type(gr.names) == "table" and #gr.names > 0 then names(gr.title, gr.names) end
  end
  local fin = {}
  for i, l in ipairs(roll.final or { "RETRO RECOMPED", "Thank you for playing!" }) do fin[#fin + 1] = { text = tostring(l), style = i == 1 and "title" or "line" } end
  cards[#cards + 1] = { lines = fin, secs = 5 }
  return lines, cards
end

-- ---- drawing helpers ----------------------------------------------------------------------------------------------------
local function K() return require("src.colosseum.plus.outpost.OutpostSkin") end
local function view(L)
  local g = love.graphics
  if L and L.view then return L.view.x, L.view.y, L.view.w, L.view.h end
  return 0, 0, g.getWidth(), g.getHeight()
end
local STYLE = { title = { 2.1, "gold" }, head = { 1.15, "gold" }, line = { 1.0, "text" }, small = { 0.72, "dim" } }
local function styleOf(s, u) local d = STYLE[s] or STYLE.line; return d[1] * u, K().COL[d[2]] end
local function lineH(f, style, u) local sc = styleOf(style, u); return K().lineH(f, sc) end

-- a POKeMON's summary model in a bag of its own (rendered live, or once and kept: `still`)
local function modelPic(st, f, m, key, w, h, still)
  st.bags = st.bags or {}
  local b = st.bags[key]
  if not b then b = { bag = { f = f } }; st.bags[key] = b end
  if still and b.canvas then return b.canvas end
  local FS = require("src.colosseum.field.FieldSummary17")
  local ok, vst = pcall(FS.view, b.bag, { species = m.species, pid = m.pid })
  if not (ok and vst and vst.model and vst.cam) then b.failed = true; return nil end
  local okr, cv = pcall(FS.render, vst, floor(w), floor(h))
  if okr and cv then M.stats.renders = M.stats.renders + 1; b.canvas = cv; return cv end
  return nil
end
local function facePic(f, m)
  local ui = K().ui(f)
  if not ui then return nil end
  local ok, img = pcall(function() return require("src.colosseum.field.Pc33Draw").face(f, ui, m) end)
  return ok and img or nil
end
-- a member's picture into the box (model, else its face picture, else a lit disc)
local function drawPic(st, f, m, key, x, y, w, h, still)
  local g = love.graphics
  local cv = modelPic(st, f, m, key, w, h, still)
  if cv then g.setColor(1, 1, 1, 1); g.draw(cv, x, y, 0, w / cv:getWidth(), h / cv:getHeight()); return true end
  M.stats.fallbacks = M.stats.fallbacks + 1
  local img = facePic(f, m)
  local s = min(w, h) * 0.8
  if img then g.setColor(1, 1, 1, 1); g.draw(img, x + (w - s) / 2, y + (h - s) / 2, 0, s / img:getWidth(), s / img:getHeight()); return true end
  g.setColor(0.6, 0.95, 1, 0.35); g.circle("fill", x + w / 2, y + h / 2, s / 2)
  g.setColor(1, 1, 1, 1)
  return false
end
-- the great screen's backdrop: a deep teal field, fine scan lines, a slow light sweep
local function screen(x, y, w, h, t, a)
  local g = love.graphics
  g.setColor(0.02, 0.09, 0.11, 0.96 * (a or 1)); g.rectangle("fill", x, y, w, h)
  g.setColor(0.25, 0.75, 0.85, 0.06 * (a or 1))
  for yy = y, y + h, 4 do g.rectangle("fill", x, yy, w, 1) end
  local sy = y + ((t * 0.35) % 1) * h
  g.setColor(0.6, 0.95, 1, 0.05 * (a or 1)); g.rectangle("fill", x, sy - 30, w, 60)
  g.setColor(1, 1, 1, 1)
end
local function frame(x, y, w, h, a)
  local g = love.graphics
  g.setColor(0.85, 0.69, 0.31, 0.9 * (a or 1)); g.setLineWidth(2); g.rectangle("line", x, y, w, h, 4, 4)
  g.setColor(1, 1, 1, 1)
end

-- ---- the panel ----------------------------------------------------------------------------------------------------------
local function close()
  local st = M.st
  M.st = nil
  if st then
    for _, b in pairs(st.bags or {}) do pcall(function() local s2 = b.bag and b.bag._sumPic17; if s2 and s2.canvas then s2.canvas:release() end end) end
    if st.done then st.done(st.result) end
  end
end
-- the credits end on black: the panel stays up as a black screen (the script goes on: its fade out, then p.creditsEnd)
-- so the room never flashes between the last card and the warp (closed anyway after M.BLACK_MAX seconds)
M.BLACK_MAX = 6
local function toBlack(st, r)
  local done = st.done
  if st.tour then pcall(function() local CT = require("src.colosseum.plus.league.CreditsTour"); st.musicWait = CT.musicOut(st.tour); CT.release(st.tour) end) end -- league7: the song fades out, the pictures go
  st.mode, st.done, st.bt = "black", nil, 0
  if done then done(r) end
end
function M.isOpen() return M.st ~= nil end
function M.open(st, done)
  st.t, st.done = 0, done
  M.st = st
  pcall(function() K().sound(nil, "open") end)
end

local function advance(st)
  if st.mode == "record" then
    if st.page <= #st.entry.mons then
      if st.pt >= M.MON_MIN then st.page = st.page + 1; st.pt = 0; M.stats.pages = M.stats.pages + 1 end
    elseif st.pt >= 1.2 then close() end
  elseif st.mode == "list" then close() end
end
function M.act(a)
  local st = M.st
  if not st then return end
  if st.mode == "record" and a == "a" then advance(st)
  elseif st.mode == "list" then
    if a == "left" or a == "up" then st.idx = max(1, st.idx - 1); st.pt = 0
    elseif a == "right" or a == "down" then st.idx = min(#st.list, st.idx + 1); st.pt = 0
    elseif a == "a" or a == "b" then close() end
    pcall(function() K().sound(nil, (a == "a" or a == "b") and "close" or "cursor") end)
  end
end
function M.touch(x, y)
  local st = M.st
  if not st then return end
  if st.mode == "record" then advance(st)
  elseif st.mode == "list" then
    local vx, _, vw = view(st.L)
    if x < vx + vw * 0.3 then M.act("left") elseif x > vx + vw * 0.7 then M.act("right") else M.act("b") end
  end
end
-- the held-skip (credits): B / START / Esc / a finger / the mouse, held M.HOLD seconds
local function held()
  local h = false
  pcall(function() h = love.keyboard.isDown("escape") or love.keyboard.isDown("backspace") or love.keyboard.isDown("x") end)
  if not h then pcall(function() for _, j in ipairs(love.joystick.getJoysticks()) do if j:isGamepad() and (j:isGamepadDown("b") or j:isGamepadDown("start")) then h = true end end end) end
  if not h then pcall(function() h = #love.touch.getTouches() > 0 end) end
  if not h then pcall(function() h = love.mouse.isDown(1) end) end
  return h
end
function M.tick()
  local st = M.st
  if not st then return end
  local dt = min(0.1, (love.timer and love.timer.getDelta and love.timer.getDelta()) or 0.016)
  st.t, st.pt = st.t + dt, (st.pt or 0) + dt
  if st.mode == "record" then
    if st.page <= #st.entry.mons and st.pt >= M.MON_SECS then st.page = st.page + 1; st.pt = 0; M.stats.pages = M.stats.pages + 1
    elseif st.page > #st.entry.mons and st.pt >= M.TEAM_SECS then close() end
  elseif st.mode == "credits" then
    if st.skippable and held() then st.hold = (st.hold or 0) + dt else st.hold = 0 end
    if st.skippable and st.hold >= M.HOLD then M.stats.skips = M.stats.skips + 1; toBlack(st, "skipped"); return end
    if st.finished then toBlack(st, "done") end
  elseif st.mode == "black" then
    st.bt = st.bt + dt
    if st.bt >= M.BLACK_MAX then M.st = nil end
  end
end

local function drawRecord(st, f, L)
  local g = love.graphics
  local vx, vy, vw, vh = view(L)
  local u = vh / 480
  local Kk = K()
  local e = st.entry
  local fadeIn = min(1, st.t / 0.4)
  g.setColor(0, 0, 0, 0.55 * fadeIn); g.rectangle("fill", vx, vy, vw, vh)
  local pw, ph = min(vw - 24 * u, 720 * u), min(vh - 24 * u, 440 * u)
  local px, py = vx + (vw - pw) / 2, vy + (vh - ph) / 2
  screen(px, py, pw, ph, st.t, fadeIn)
  frame(px, py, pw, ph, fadeIn)
  Kk.text(f, "HALL OF FAME", px + 16 * u, py + 10 * u, { color = Kk.COL.gold, scale = 1.25 * u })
  Kk.text(f, ("ENTRY No. %d"):format(e.n or 0), px, py + 12 * u, { color = Kk.COL.text, scale = 0.9 * u, align = "right", w = pw - 16 * u })
  local who = st.player or "WES"
  if st.page <= #e.mons then
    local m = e.mons[st.page]
    local bw, bh = min(pw * 0.62, 400 * u), min(ph * 0.62, 300 * u)
    local bx, by = px + (pw - bw) / 2, py + 44 * u
    -- the scan: the picture revealed top to bottom behind a bright beam over the page's first 0.9 s
    local k = min(1, st.pt / 0.9)
    g.setScissor(floor(bx), floor(by), floor(bw), max(1, floor(bh * k)))
    drawPic(st, f, m, "rec" .. st.page, bx, by, bw, bh, false)
    g.setScissor()
    if k < 1 then
      g.setColor(0.7, 1, 1, 0.75); g.rectangle("fill", bx, by + bh * k - 2 * u, bw, 4 * u)
      g.setColor(0.6, 1, 1, 0.18); g.rectangle("fill", bx, by + bh * k - 18 * u, bw, 16 * u)
    end
    g.setColor(1, 1, 1, 1)
    local ty = by + bh + 10 * u
    Kk.text(f, m.name or "?", px, ty, { color = Kk.COL.text, scale = 1.5 * u, align = "center", w = pw })
    local lh = Kk.lineH(f, 1.5 * u)
    local spn = st.speciesName and st.speciesName(m.species) or nil
    local sub = ("Lv %d"):format(m.level or 1) .. ((spn and spn ~= m.name) and ("   /" .. spn) or "") .. "   OT " .. who
    Kk.text(f, sub, px, ty + lh + 2 * u, { color = Kk.COL.dim, scale = 0.95 * u, align = "center", w = pw })
    Kk.text(f, ("%d / %d"):format(st.page, #e.mons), px, py + ph - 26 * u, { color = Kk.COL.dim, scale = 0.8 * u, align = "right", w = pw - 16 * u })
  else
    -- the whole team: two rows of three cards (each picture rendered once, then kept)
    local tk = min(1, st.pt / 0.5)
    Kk.text(f, "WELCOME TO THE HALL OF FAME!", px, py + 44 * u, { color = Kk.COL.gold, scale = 1.35 * u, align = "center", w = pw })
    Kk.text(f, "CHAMPION " .. who .. "   " .. tostring(e.date or ""), px, py + 44 * u + Kk.lineH(f, 1.35 * u) + 4 * u, { color = Kk.COL.text, scale = 0.9 * u, align = "center", w = pw })
    local cols, rows = 3, 2
    local gx, gy = px + 20 * u, py + 110 * u
    local cw, ch = (pw - 40 * u) / cols, (ph - 130 * u) / rows
    for i, m in ipairs(e.mons) do
      local c, r = (i - 1) % cols, floor((i - 1) / cols)
      local cx, cy = gx + c * cw + 4 * u, gy + r * ch + 4 * u
      g.setColor(0.08, 0.2, 0.24, 0.85 * tk); g.rectangle("fill", cx, cy, cw - 8 * u, ch - 8 * u, 4, 4)
      frame(cx, cy, cw - 8 * u, ch - 8 * u, tk)
      local pwi, phi = cw - 24 * u, ch - 52 * u
      drawPic(st, f, m, "team" .. i, cx + 8 * u, cy + 6 * u, pwi, phi, true)
      Kk.text(f, m.name or "?", cx, cy + ch - 44 * u, { color = Kk.COL.text, scale = 0.95 * u, align = "center", w = cw - 8 * u, fit = true })
      Kk.text(f, ("Lv %d"):format(m.level or 1), cx, cy + ch - 26 * u, { color = Kk.COL.dim, scale = 0.8 * u, align = "center", w = cw - 8 * u })
    end
  end
end

local function drawList(st, f, L)
  local g = love.graphics
  local vx, vy, vw, vh = view(L)
  local u = vh / 480
  local Kk = K()
  g.setColor(0, 0, 0, 0.55); g.rectangle("fill", vx, vy, vw, vh)
  local pw, ph = min(vw - 24 * u, 720 * u), min(vh - 24 * u, 440 * u)
  local px, py = vx + (vw - pw) / 2, vy + (vh - ph) / 2
  screen(px, py, pw, ph, st.t, 1)
  frame(px, py, pw, ph, 1)
  local e = st.list[st.idx]
  Kk.text(f, "HALL OF FAME RECORDS", px + 16 * u, py + 10 * u, { color = Kk.COL.gold, scale = 1.2 * u })
  Kk.text(f, ("No. %d   %s"):format(e.n or 0, tostring(e.date or "")), px, py + 12 * u, { color = Kk.COL.text, scale = 0.9 * u, align = "right", w = pw - 16 * u })
  local cols, rows = 3, 2
  local gx, gy = px + 20 * u, py + 56 * u
  local cw, ch = (pw - 40 * u) / cols, (ph - 110 * u) / rows
  for i, m in ipairs(e.mons) do
    local c, r = (i - 1) % cols, floor((i - 1) / cols)
    local cx, cy = gx + c * cw + 4 * u, gy + r * ch + 4 * u
    g.setColor(0.08, 0.2, 0.24, 0.85); g.rectangle("fill", cx, cy, cw - 8 * u, ch - 8 * u, 4, 4)
    frame(cx, cy, cw - 8 * u, ch - 8 * u, 1)
    drawPic(st, f, m, e.n .. ":" .. i, cx + 8 * u, cy + 6 * u, cw - 24 * u, ch - 52 * u, true)
    Kk.text(f, m.name or "?", cx, cy + ch - 44 * u, { color = Kk.COL.text, scale = 0.95 * u, align = "center", w = cw - 8 * u, fit = true })
    Kk.text(f, ("Lv %d"):format(m.level or 1), cx, cy + ch - 26 * u, { color = Kk.COL.dim, scale = 0.8 * u, align = "center", w = cw - 8 * u })
  end
  local hint = ("%d / %d      < > PAGE      A / B CLOSE"):format(st.idx, #st.list)
  Kk.text(f, hint, px, py + ph - 28 * u, { color = Kk.COL.dim, scale = 0.8 * u, align = "center", w = pw })
end

local function drawCredits(st, f, L)
  local g = love.graphics
  local vx, vy, vw, vh = view(L)
  local u = vh / 480
  local Kk = K()
  local a0 = min(1, st.t / 1.2)
  -- league7: the TOUR behind the roll (plus/league/CreditsTour: slow pans over the player's own pictures of the journey's
  -- rooms, a dim band under the text) and the game's ending song; no picture at all -> the night sky below
  local okT, toured = pcall(require("src.colosseum.plus.league.CreditsTour").draw, st, f, vx, vy, vw, vh, u, a0,
    function(text, x, y, al) Kk.text(f, text, x, y, { color = { 1, 0.9, 0.6, 0.85 * al }, scale = 0.8 * u }) end) -- league7
  if not (okT and toured) then -- league7
  -- the night backdrop: deep blue to black, slow golden motes rising
  g.setColor(0.01, 0.015, 0.03, a0); g.rectangle("fill", vx, vy, vw, vh)
  -- (league6 p6c: one lighter rectangle read as a hard line across the roll - a smooth 32-band rise to the horizon)
  local NB = 32
  for i = 0, NB - 1 do
    local k = i / (NB - 1)
    g.setColor(0.05, 0.08, 0.14, 0.6 * a0 * k * k)
    local y0, y1 = math.floor(vy + vh * (0.3 + 0.7 * i / NB) + 0.5), math.floor(vy + vh * (0.3 + 0.7 * (i + 1) / NB) + 0.5)
    g.rectangle("fill", vx, y0, vw, y1 - y0) -- (whole-pixel edges: no 1-px overlap stripes)
  end
  end -- league7 (the night sky only without a tour)
  st.motes = st.motes or {}
  if #st.motes == 0 then local r = love.math.newRandomGenerator(5006); for i = 1, 48 do st.motes[i] = { r:random(), r:random(), 0.3 + r:random() * 0.7, r:random() * 6.28 } end end
  for _, mo in ipairs(st.motes) do
    local yy = vy + vh - ((mo[2] * vh + st.t * 12 * mo[3] * u) % (vh + 20 * u))
    local xx = vx + mo[1] * vw + sin(st.t * 0.4 + mo[4]) * 10 * u
    g.setColor(1, 0.86, 0.5, 0.25 * mo[3] * a0 * ((okT and toured) and 0.6 or 1)); g.circle("fill", xx, yy, 1.6 * u * mo[3] + 0.6) -- league7: fainter over the tour
  end
  g.setColor(1, 1, 1, 1)
  if not st.cardMode then
    -- the scrolling roll
    local y = vy + vh + 10 * u - st.t * M.SCROLL * u
    for _, ln in ipairs(st.lines) do
      y = y + ln.gap * u
      local sc, col = styleOf(ln.style, u)
      local h = Kk.lineH(f, sc)
      if y > vy - h and y < vy + vh then
        local a = min(1, (y - vy) / (60 * u), (vy + vh - y) / (40 * u))
        Kk.text(f, ln.text, vx, y, { color = { col[1], col[2], col[3], max(0, a) }, scale = sc, align = "center", w = vw })
      end
      y = y + h
    end
    if y < vy - 10 * u then st.cardMode, st.card, st.ct = true, 1, 0 end
  else
    -- the THANK-YOU cards and the last card (fade in, hold, fade out)
    local dt = min(0.1, (love.timer and love.timer.getDelta and love.timer.getDelta()) or 0.016)
    st.ct = st.ct + dt
    local c = st.cards[st.card]
    if not c then st.finished = true; return end
    local secs = c.secs or 4
    local a = min(1, st.ct / 0.8, max(0, (secs - st.ct) / 0.8))
    local tot = 0
    for i, ln in ipairs(c.lines) do tot = tot + lineH(f, ln.style, u) + (i > 1 and 8 * u or 0) end
    local y = vy + (vh - tot) / 2
    for i, ln in ipairs(c.lines) do
      local sc, col = styleOf(ln.style, u)
      Kk.text(f, ln.text, vx + 20 * u, y, { color = { col[1], col[2], col[3], a }, scale = sc, align = "center", w = vw - 40 * u })
      y = y + Kk.lineH(f, sc) + 8 * u
    end
    if st.ct >= secs then st.card, st.ct = st.card + 1, 0 end
  end
  if st.skippable then
    local k = min(1, (st.hold or 0) / M.HOLD)
    local txt = "HOLD B: SKIP"
    local x, y = vx + vw - Kk.width(f, txt, 0.8 * u) - 18 * u, vy + vh - 30 * u
    Kk.text(f, txt, x, y, { color = { 1, 1, 1, 0.7 }, scale = 0.8 * u })
    if k > 0 then g.setColor(0.95, 0.8, 0.3, 0.9); g.rectangle("fill", x, y + Kk.lineH(f, 0.8 * u) + 2, Kk.width(f, txt, 0.8 * u) * k, 2); g.setColor(1, 1, 1, 1) end
  end
end

function M.draw(s, f, L)
  local st = M.st
  if not st then return end
  st.L = L
  local g = love.graphics
  g.push("all")
  if st.mode == "record" then drawRecord(st, f, L)
  elseif st.mode == "list" then drawList(st, f, L)
  elseif st.mode == "credits" then drawCredits(st, f, L)
  elseif st.mode == "black" then local vx, vy, vw, vh = view(L); g.setColor(0, 0, 0, 1); g.rectangle("fill", vx, vy, vw, vh) end
  g.pop()
end

require("src.colosseum.plus.ui.PlusPanels").register({ id = "league_fame", isOpen = M.isOpen, act = M.act, touch = M.touch, draw = M.draw, tick = M.tick })

-- ---- the script calls ---------------------------------------------------------------------------------------------------
function M.script(p, runner, th)
  local host, store = runner.host, runner.store
  local function waitPanel(st)
    th.blocked, th.result = true, nil
    M.open(st, function(r) th.result = r; th.blocked = false end)
    if th.blocked then coroutine.yield() end
    return th.result
  end
  local function base()
    return { player = host.playerName and host.playerName() or "WES", speciesName = host.speciesName }
  end
  function p.fameRecord()
    local mons = M.partyRows(host.party and host.party() or {})
    local date = os.date("%Y-%m-%d")
    local n = M.record(store, mons, date)
    th.changed = true
    local st = base()
    st.mode, st.page, st.pt = "record", 1, 0
    st.entry = { n = n, date = date, mons = mons }
    waitPanel(st)
    return n
  end
  function p.fameCount() return M.count(store) end
  function p.fameView()
    local list = M.entries(store)
    if #list == 0 then return false end
    M.stats.views = M.stats.views + 1
    local st = base()
    st.mode, st.idx, st.pt, st.list = "list", 1, 0, list
    waitPanel(st)
    return true
  end
  function p.credits()
    local lines, cards = M.rollData()
    local st = base()
    st.mode, st.lines, st.cards = "credits", lines, cards
    st.skippable = store:flag("league.credits_seen") == true
    M.stats.rolls = M.stats.rolls + 1
    local r = waitPanel(st)
    -- league7: the credits song's fade out plays over the black screen, then it stops (the next room starts its own music)
    if (st.musicWait or 0) > 0 and p.wait then p.wait(st.musicWait) end -- league7
    if st.tour then pcall(require("src.colosseum.plus.league.CreditsTour").musicStop, st.tour) end -- league7
    if not store:flag("league.credits_seen") then store:setFlag("league.credits_seen", true); th.changed = true end
    return r ~= "skipped"
  end
  -- the black screen the roll ended on comes down (after the script's own fade out)
  function p.creditsEnd() if M.st and M.st.mode == "black" then M.st = nil end end
end

return M
