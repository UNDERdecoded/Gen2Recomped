-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SUMMARY'S OTHER FIELDS AND PAGES (round 15), for FieldPartyActions.
--
-- Pages (the three page-name pictures of window 0x53, left / right change
-- them): 0x54 info, 0x56 moves, 0x58 ribbons (start.dol's window rows).
-- FROM THE GAME'S DATA (SummaryImport, ColosseumBattleData, the windows):
--   * info: the type names (the type table) in the two type boxes right of
--     TYPE/ (332,132 / 412,132), the ability's name + description on the
--     text line pair (186 / 206), the nature line from message 11213 (its
--     control code 0x55 = the nature name, 0x34 = the level), EXP.POINTS /
--     NEXT LV. in their value boxes (515,348 / 515,368) and the EXP bar's
--     fill (344, 195 x 14).
--   * moves: the five row frames (235, 92 + 26k): the move's type in the
--     79 x 27 type box, its name and PP; the chosen move's POWER / ACCURACY
--     (labels 11221 / 11222, boxes 357,249 / 530,249) and its description
--     (248,276 351 x 39). Up / down move the cursor on this page.
--   * ribbons: the frame only (the port keeps no ribbons).
-- RECONSTRUCTED: text in place of the type pictures, the EXP bar's colour,
-- the move rows' text x, the chosen row's colour. ROLLED (the game rolls them
-- when a POKeMON is made; the port's story party had none): a personality
-- value per member (nature = pid % 25, ability slot = pid % 2), EXP = the
-- growth rate's total for the level (Gen 3 rules).

local PA = require("src.colosseum.field.FieldPartyActions")
local SI = require("src.colosseum.SummaryImport")

local S = {}
S.PAGES = { 0x54, 0x56, 0x58 }
S.WHITE, S.GOLD, S.DIM = { 1, 1, 1, 1 }, { 1, 0.86, 0.35, 1 }, { 0.75, 0.8, 0.85, 1 }
S.SHADOW = { 0, 0, 0, 0.6 }
S.EXP_FILL = { 0.35, 0.75, 1, 1 } -- reconstructed

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

function S.data(f)
  if f._sum15 ~= nil then return f._sum15 or nil end
  local ok, d = pcall(f.cache.loadLua, f.cache, SI.PATH)
  f._sum15 = ok and type(d) == "table" and d or false
  return f._sum15 or nil
end

function S.moves(f)
  if f._moves15 ~= nil then return f._moves15 or nil end
  local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.ColosseumBattleData").PATH)
  f._moves15 = ok and type(d) == "table" and d.moves or false
  return f._moves15 or nil
end

-- the member's rolled values (kept in the party, so saved with it)
function S.ensure(m, sp)
  if type(m.pid) ~= "number" then
    local rnd = love and love.math and love.math.random or math.random
    m.pid = rnd(0, 0x7FFFFFFF)
  end
  m.nature = m.nature or (m.pid % 25)
  if not m.ability and sp then
    local a2 = sp.a and sp.a[2] or 0
    m.ability = (m.pid % 2 == 1 and a2 ~= 0) and a2 or (sp.a and sp.a[1] or 0)
  end
  if type(m.exp) ~= "number" and sp then m.exp = SI.expFor(sp.g or 0, m.level or 1) end
  m.metLevel = m.metLevel or m.level
  return m
end

-- the page-name picture (window 0x53's three callback sprites, in element
-- order: info, ribbons, moves - seen on screen, the callback is not read)
S.PICTURE = { [0x54] = 1, [0x58] = 2, [0x56] = 3 }
function S.pictureIndex(page) return S.PICTURE[page] or 1 end

function S.pageIndex(page)
  for k, p in ipairs(S.PAGES) do if p == page then return k end end
  return 1
end

function S.pageKey(bag, W, u, key)
  if key == "left" or key == "right" then
    local k = S.pageIndex(u.page)
    k = key == "right" and (k % #S.PAGES + 1) or ((k - 2) % #S.PAGES + 1)
    if W:window(S.PAGES[k]) then u.page = S.PAGES[k] end
    u.moveSel = 1
    PA.sound(bag, W, PA.SUMMARY, "move")
    bag.stats.summaryPages = (bag.stats.summaryPages or 0) + 1
    return true
  end
  if u.page == 0x56 and (key == "up" or key == "down") then
    local m = bag:party()[u.mon] or {}
    local n = math.max(1, #(m.moves or {}))
    u.moveSel = u.moveSel or 1
    if key == "up" then u.moveSel = (u.moveSel - 2) % n + 1 else u.moveSel = u.moveSel % n + 1 end
    PA.sound(bag, W, PA.SUMMARY, "move")
    return true
  end
  return false
end

-- a common message with its line breaks (0x01 0x00) as spaces
function S.raw(bag, id)
  local shop = bag:shop()
  local c = shop and shop:common()
  local s = c and id and c[id]
  if type(s) ~= "string" then return nil end
  return (s:gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", ""))
end

local function textOf(bag, id)
  if not id then return nil end
  local s = bag:common(id, nil)
  return type(s) == "string" and s or nil
end

-- message 11213 with its codes: 0x55 the nature name, 0x34 the level
local function natureLine(bag, W, ui, natureName, level)
  local raw = bag:pocketText(11213, nil) or ""
  local s = raw:gsub("\1U", natureName or ""):gsub("\0014", tostring(level or "")):gsub("\1.", "")
  return clean(s)
end

local function info(bag, W, ui, u, put, m, vb, d)
  local sp = d and d.species and m.species and d.species[m.species]
  S.ensure(m, sp)
  local th = ui:lineHeight(1)
  -- the two type boxes right of TYPE/ (callback boxes of 79 x 27 on its line)
  local typeBoxes = {}
  for _, el in ipairs(W:elements(0x54)) do
    local e = el.e
    if e.s == 0 and e.cb and e.w == 79 and e.h == 27 and e.y < 160 then typeBoxes[#typeBoxes + 1] = e end
  end
  table.sort(typeBoxes, function(a, b) return a.x < b.x end)
  if sp and d.types then
    local t1, t2 = sp.t[1], sp.t[2]
    local list = { t1 }
    if t2 ~= t1 then list[2] = t2 end
    for k, t in ipairs(list) do
      local e = typeBoxes[k]
      local name = textOf(bag, d.types[t])
      if e and not (require("src.colosseum.front.TypePic6").draw(bag.f, W, ui, e, t)) and name then put(e, clean(name), { align = "center" }) end -- front r6: the type's picture (0x8009567C), text only without it
    end
  end
  -- ability: name + description on the line pair (y 186 / 206)
  local lines = {}
  for _, el in ipairs(W:elements(0x54)) do
    local e = el.e
    if e.s == 0 and e.cb and e.w == 351 and e.h == 18 then lines[#lines + 1] = e end
  end
  table.sort(lines, function(a, b) return a.y < b.y end)
  local ab = m.ability
  if ab and ab > 0 and d.abilities then
    local an = textOf(bag, d.abilities[ab])
    if an and lines[1] then put(lines[1], clean(an), { color = S.GOLD }) end
    local desc = d.abilityDesc and textOf(bag, d.abilityDesc[ab])
    if desc and lines[2] then put(lines[2], clean(desc)) end
  end
  -- the nature line (y 402)
  local nn = d.natures and textOf(bag, d.natures[m.nature])
  if nn and lines[3] then put(lines[3], natureLine(bag, W, ui, clean(nn), m.metLevel)) end
  -- EXP / to the next level
  if sp then
    local cur = m.exp or 0
    local lv = m.level or 1
    local now, nxt = SI.expFor(sp.g or 0, lv), SI.expFor(sp.g or 0, math.min(100, lv + 1))
    local e1 = vb[11211] and vb[11211].box
    local e2 = vb[11212] and vb[11212].box
    if e1 then put(e1.e, tostring(cur), { align = "right" }) end
    if e2 then put(e2.e, tostring(math.max(0, nxt - cur)), { align = "right" }) end
    -- the EXP bar's run-time fill (element 344, flag 0x40)
    for _, el in ipairs(W:elements(0x54)) do
      local e = el.e
      if e.s == 0 and e.cb and e.w == 195 and e.h == 14 then
        local frac = nxt > now and math.max(0, math.min(1, (cur - now) / (nxt - now))) or 1
        local g = love.graphics
        g.setColor(S.EXP_FILL)
        g.rectangle("fill", e.x + 2, e.y + 3, math.floor((e.w - 4) * frac), e.h - 6)
        g.setColor(1, 1, 1, 1)
      end
    end
  end
end

local function movesPage(bag, W, ui, u, put, m, d)
  local mv = S.moves(bag.f) or {}
  local frames, typeBoxes = {}, {}
  local power, acc, descBox
  for _, el in ipairs(W:elements(0x56)) do
    local e = el.e
    if e.s == 0 and e.cb and e.w == 388 and e.h == 25 then frames[#frames + 1] = e end
    if e.s == 0 and e.cb and e.w == 79 and e.h == 27 and e.y < 230 then typeBoxes[#typeBoxes + 1] = e end
    if e.s == 0 and e.cb and e.w == 351 and e.h == 39 and e.y < 300 then descBox = e end
  end
  table.sort(frames, function(a, b) return a.y < b.y end)
  table.sort(typeBoxes, function(a, b) return a.y < b.y end)
  local vb = PA.valueBoxes(W, 0x56)
  for mid, v in pairs(vb) do put(v.label.e, clean(W:label(mid, ui, 1) or "")) end
  u.moveSel = u.moveSel or 1
  local list = m.moves or {}
  for k = 1, math.min(4, #list) do
    local id = list[k]
    local row = mv[id]
    local fr = frames[k]
    if fr and row then
      local sel = k == u.moveSel
      local tb = typeBoxes[k]
      local tn = d and d.types and textOf(bag, d.types[row.type])
      if tb and require("src.colosseum.front.TypePic6").draw(bag.f, W, ui, tb, row.type) then tn = nil end -- front r6: the move's type picture (0x80094650)
      if tb and tn then
        local sc = 0.75
        local tw = (ui:textWidth(1, clean(tn)) or 0) * sc
        ui:text(1, clean(tn), tb.x + (tb.w - tw) / 2, tb.y + (tb.h - ui:lineHeight(1) * sc) / 2, { color = S.DIM, shadow = S.SHADOW, scale = sc })
      end
      local name = textOf(bag, row.name) or ("#" .. id)
      local x0 = tb and (tb.x + tb.w + 6) or (fr.x + 90)
      ui:text(1, clean(name), x0, fr.y + (fr.h - ui:lineHeight(1)) / 2, { color = sel and S.GOLD or S.WHITE, shadow = S.SHADOW })
      local ppMax = row.pp or 0
      local pp = (m.pp and m.pp[k]) or ppMax
      do local okI, I51 = pcall(require, "src.colosseum.field.Items51"); if okI and I51.ppOf and m.moves and m.moves[k] == id then pp, ppMax = I51.ppOf(m, k, row.pp or 0) end end -- items: PP UP maxima, a replaced move's old PP not shown
      local ppText = ("%d/%d"):format(pp, ppMax)
      ui:text(1, ppText, fr.x + fr.w - 12 - (ui:textWidth(1, ppText) or 60), fr.y + (fr.h - ui:lineHeight(1)) / 2,
        { color = sel and S.GOLD or S.WHITE, shadow = S.SHADOW })
    end
  end
  local row = mv[list[u.moveSel] or -1]
  if row then
    local pw = vb[11221] and vb[11221].box
    local ac = vb[11222] and vb[11222].box
    if pw then put(pw.e, (row.power or 0) > 1 and tostring(row.power) or "---", { align = "right" }) end
    if ac then put(ac.e, (row.acc or 0) > 0 and tostring(row.acc) or "---", { align = "right" }) end
    local desc = S.raw(bag, row.desc)
    if descBox and desc then
      for k, line in ipairs(ui:wrap(1, desc, descBox.w)) do
        if k > 2 then break end
        ui:text(1, line, descBox.x, descBox.y + (k - 1) * ui:lineHeight(1), { color = S.WHITE, shadow = S.SHADOW })
      end
    end
  end
end

function S.extra(bag, W, ui, u, put, m, L, vb)
  local d = S.data(bag.f)
  bag.stats.summaryDraws = (bag.stats.summaryDraws or 0) + 1
  if u.page == 0x54 then
    if vb then info(bag, W, ui, u, put, m, vb, d) end
  elseif u.page == 0x58 then
    -- RIBBONS TOTAL: the port keeps no ribbons
    for _, el in ipairs(W:elements(0x58)) do
      local e = el.e
      if e.s == 0 and e.cb and e.w == 44 and e.h == 22 then put(e, "0", { align = "center" }) end
    end
  elseif u.page == 0x56 then
    local sp = d and d.species and m.species and d.species[m.species]
    S.ensure(m, sp)
    movesPage(bag, W, ui, u, put, m, d)
  end
  -- the page title: the page's own name (INFO / the moves / ribbons labels are pictures)
end

PA.extra, PA.pageKey, PA.pageIndex = S.extra, S.pageKey, S.pictureIndex

return S
