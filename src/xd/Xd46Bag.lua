-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 46 (XD-MENUS, -- xd46m): THE BAG'S ITEM WINDOW AND ITS X MOVE / R SORT.
--   * THE ITEM WINDOW (Dolphin kit xd/menus46 frames/b46 f420 / 540 / 660): USE / GIVE / TOSS / CANCEL (xd_r13 17042 /
--     17043 / 17044 / 17045) in the party's action window's frame and capsules (start.dol window 0x4F: the 9-slice parts
--     100 .. 105, the capsule part 195, the cursor 194), drawn at Dolphin's place and size (frame x 368 .. 621, y 211 .. 327,
--     rows 25.5 apart), the help window's line "What would you like to do?" (17046). The window id the bag code opens
--     is not read: 0x4F's elements stand in (RECONSTRUCTED place). USE = FieldBag's use, GIVE = the party list then
--     Xd20Menu.give, TOSS = one thrown away (RECONSTRUCTED: the game asks how many - not ported), CANCEL / B = back.
--   * X MOVE / R SORT (Dolphin a43c f1560 / b46 f300): the bag window 0x2C's own elements 199 .. 206 (capsules 135 / 134
--     of texture 5834, the X / R glyphs 136 / 137, MOVE 15381 / SORT 15382), shown on a pocket with items. MOVE (pad X,
--     key C): the chosen item is picked ("Move where?" 15021), A drops it before the row under the cursor; SORT (pad R,
--     key R): back to the item-number order. The order is kept per pocket in the save (XdState.bagOrder46).
--     RECONSTRUCTED: the game's sort key (the item number assumed) and its move animation.

local M = {}
M.ON = true
M.WIN = 0x4F
M.FRAME, M.ROW0, M.PITCH = { 368, 211, 253, 116 }, 8, 25.5 -- xd46m: measured on Dolphin b46 f420 (RECONSTRUCTED place / size)
M.CAP_DX, M.CAP_W, M.CSR_DX, M.TEXT_DX, M.CAP_H = 16, 224, 21, 42, 26
M.TEXT = { use = 17042, give = 17043, toss = 17044, cancel = 17045, ask = 17046 }
M.ROWS = { "use", "give", "toss", "cancel" }
M.BAGWIN, M.MS_FIRST, M.MS_LAST = 0x2C, 199, 206
M.stats = { uses = 0, gives = 0, tosses = 0, moves = 0, sorts = 0 }

local function doc(f) local W = require("src.xd.Xd21Win"); return W.doc(f and f.cache), W end

-- the r13 text (USE / GIVE / ...)
function M.label(f, id, fb)
  if f._r13t == nil then
    local ok, t = pcall(f.cache.loadLua, f.cache, "data/generated/xd_r13.lua")
    f._r13t = ok and type(t) == "table" and t or false
  end
  local v = f._r13t and f._r13t[id]
  if type(v) ~= "string" then return fb end
  return (v:gsub("\1%z", " "):gsub("[%z\1-\31]", ""))
end

-- (pure) apply a saved order to a pocket's ids (ids not in the order keep the item-number order, after)
function M.ordered(ids, order)
  if not order or #order == 0 then return ids end
  local pos = {}
  for i, id in ipairs(order) do pos[id] = pos[id] or i end
  local out = {}
  for _, id in ipairs(ids) do out[#out + 1] = id end
  table.sort(out, function(a, b)
    local pa, pb = pos[a], pos[b]
    if pa and pb then return pa < pb end
    if pa then return true end
    if pb then return false end
    return a < b
  end)
  return out
end
-- (pure) move ids[from] to before ids[to] (to may be #ids + 1 = the end); returns the new list
function M.moved(ids, from, to)
  local out = {}
  for _, id in ipairs(ids) do out[#out + 1] = id end
  if not out[from] then return out end
  local id = table.remove(out, from)
  if to > from then to = to - 1 end
  to = math.max(1, math.min(#out + 1, to))
  table.insert(out, to, id)
  return out
end

local function state(bag) -- the save itself (the shop's st is a read proxy that keeps only money / coupons)
  local real = bag.f and bag.f.scripts and bag.f.scripts.state
  if type(real) == "table" then return real end
  local sh = bag.shop and bag:shop(); return sh and sh.st
end

function M.install(bag)
  if bag._xd46 then return end
  bag._xd46 = true
  local oTab = bag.tabItems
  bag.tabItems = function(b, k)
    local ids = oTab(b, k)
    local st = state(b)
    local ord = st and st.bagOrder46 and st.bagOrder46[k]
    return M.ordered(ids, ord)
  end
  local oTouch = bag.touchpressed
  bag.touchpressed = function(b, L, x, y, ...) -- the item window by touch: a row = pick + A, outside = B
    local u = b.ui
    if M.ON and u and u.kind == "item46" and u.qty47 then return require("src.xd.Xd47Bag").touch(b, u, x, y) end -- xd47m
    if M.ON and u and u.kind == "item46" and u.rects46 then
      local r = u.rects46
      local k = math.floor((y - r.y) / r.pitch) + 1
      if x >= r.x and x <= r.x + r.w and k >= 1 and k <= #M.ROWS then u.sel = k; return M.key(b, "return") end
      return M.key(b, "escape")
    end
    return oTouch(b, L, x, y, ...)
  end
  local oPad = bag.gamepadpressed
  bag.gamepadpressed = function(b, btn)
    if M.ON and b.ui and b.ui.kind == "bag" then
      if btn == "x" then return M.key(b, "c") end
      if btn == "rightshoulder" then return M.key(b, "r") end
    end
    return oPad(b, btn)
  end
end

-- keys (before Xd20Menu / FieldBag); true = used
function M.key(bag, key)
  if not M.ON then return false end
  local u = bag.ui
  if not u then return false end
  local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
  local B = key == "escape" or key == "backspace" or key == "x"
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  if u.kind == "item46" then
    if u.qty47 then return require("src.xd.Xd47Bag").key(bag, u, key) end -- xd47m: TOSS's quantity prompt
    if up then u.sel = (u.sel - 2) % 4 + 1 return true end
    if down then u.sel = u.sel % 4 + 1 return true end
    if B then bag.ui = u.back return true end
    if A then
      local r = M.ROWS[u.sel]
      if r == "use" then
        local act = { kind = "action", item = u.item, sel = 1, back = u.back }
        bag.ui = act
        M.stats.uses = M.stats.uses + 1
        if not bag:use(u.item) then local note = act.note; bag.ui = u.back; bag.ui.note = note end
      elseif r == "give" then
        bag.ui = { kind = "party", sel = 1, back = u.back, give46 = u.item }
      elseif r == "toss" and require("src.xd.Xd47Bag").ON then require("src.xd.Xd47Bag").open(bag, u) -- xd47m: "Toss how many?" (window 0x2F, Dolphin t47)
      elseif r == "toss" then
        local sh = bag:shop()
        if sh then sh:add(u.item, -1); M.stats.tosses = M.stats.tosses + 1 end
        bag.ui = u.back
        bag.ui.note = "Threw away one."
      else bag.ui = u.back end
    end
    return true
  end
  if u.kind == "party" and u.give46 then
    if A then
      local party = bag:party()
      if (u.sel or 1) <= #party then
        local X20 = require("src.xd.Xd20Menu")
        u.msg20 = X20.give(bag, u.sel, u.give46)
        M.stats.gives = M.stats.gives + 1
        u.give46 = nil
        u.done46 = true
      else bag.ui = u.back end
      return true
    end
    if B then bag.ui = u.back return true end
    return false
  end
  if u.kind == "party" and u.done46 and not u.msg20 and B then bag.ui = u.back return true end
  if u.kind == "bag" and not u.give20 then
    local tab = u.tab or 1
    local list = bag:tabItems(tab)
    if u.move46 then
      if A or key == "c" then
        local from
        for i, id in ipairs(list) do if id == u.move46 then from = i end end
        if from then
          local st = state(bag)
          if st then
            st.bagOrder46 = st.bagOrder46 or {}
            st.bagOrder46[tab] = M.moved(list, from, math.min(u.sel or 1, #list + 1))
            st.dirty = true
          end
          M.stats.moves = M.stats.moves + 1
        end
        u.move46 = nil
        return true
      end
      if B then u.move46 = nil return true end
      return false
    end
    if key == "c" and #list > 1 and list[u.sel or 1] then u.move46 = list[u.sel or 1] return true end
    if key == "r" and #list > 1 then
      local st = state(bag)
      if st then st.bagOrder46 = st.bagOrder46 or {}; st.bagOrder46[tab] = nil; st.dirty = true end
      M.stats.sorts = M.stats.sorts + 1
      return true
    end
    if A and list[u.sel or 1] then bag.ui = { kind = "item46", item = list[u.sel or 1], sel = 1, back = u } return true end
  end
  return false
end

-- the bag window's X MOVE / R SORT (window 0x2C elements 199 .. 206), over Xd11Bag's screen
function M.drawMoveSort(ui, bag, L, ox, oy, s)
  local f = ui.f
  local d, W = doc(f)
  if not d then return false end
  bag._ms46 = bag._ms46 or W.open(d, M.BAGWIN, { anim = false }) or false
  local inst = bag._ms46 or nil
  if not inst then return false end
  W.draw(f, inst, ox, oy, s, {
    show = function(el) return el.i >= M.MS_FIRST and el.i <= M.MS_LAST end,
    text = function(el, x, y, w, h, a)
      local t = require("src.xd.Xd11Bag").text(f, el.e.text, el.e.text == 15381 and "MOVE" or "SORT")
      ui.g:text(1, t, ox + x * s, oy + (y + 1) * s, { scale = s, color = { 1, 1, 1, a } })
    end })
  return true
end

-- the item window over the bag
function M.drawItem(ui, bag, L)
  local u = bag.ui
  if u.qty47 then local ok47, d47 = pcall(require("src.xd.Xd47Bag").draw, ui, bag, L); bag.ui = u; if ok47 and d47 then return true end end -- xd47m: the quantity prompt instead of the item window
  local f = ui.f
  local back = u.back
  back.help46 = M.label(f, M.TEXT.ask, "What would you like to do?")
  bag.ui = back
  local ok = pcall(require("src.xd.Xd11Bag").draw, ui, bag, L)
  bag.ui = u
  back.help46 = nil
  if not ok then return false end
  local d, W = doc(f)
  if not d then return true end
  local vx, vy, vw, vh = L.view.x, L.view.y, L.view.w, L.view.h
  local s = math.min(vw / 640, vh / 480)
  local ox0, oy0 = vx + (vw - 640 * s) / 2, vy + (vh - 480 * s) / 2
  -- the frame (parts 0x64 .. 0x69 as window 0x4F lays them: corners 105, sides 104, top / bottom 102, middle 100) at Dolphin's
  -- place and size, the rows at Dolphin's pitch (b46 f420: frame x 368 .. 621, y 211 .. 327, rows 25.5 apart)
  local fr = M.FRAME
  local x0, y0, w, h = fr[1], fr[2], fr[3], fr[4]
  local rows1 = u.rows1 or M.ROWS -- xdbag1: the battle's item window lists USE / CANCEL, bottom where the field's is (Dolphin bg3 f880: y 264 .. 332)
  if u.rows1 then local cut = (#M.ROWS - #rows1) * M.PITCH; y0, h = y0 + cut, h - cut end -- xdbag1
  local wh = { 255, 255, 255, 255 }
  local cw = w - 64
  for _, p in ipairs({
    { 105, x0, y0, 32, 12 }, { 102, x0 + 32, y0, cw, 12 }, { 105, x0 + w - 32, y0, -32, 12 },
    { 104, x0, y0 + 12, 32, h - 24 }, { 100, x0 + 32, y0 + 12, cw, h - 24 }, { 104, x0 + w - 32, y0 + 12, -32, h - 24 },
    { 105, x0, y0 + h - 12, 32, -12 }, { 102, x0 + 32, y0 + h - 12, cw, -12 }, { 105, x0 + w - 32, y0 + h - 12, -32, -12 } }) do
    W.drawPart(f, d, p[1], p[2], p[3], p[4], p[5], wh, ox0, oy0, s)
  end
  local now = love.timer.getTime()
  for k, key in ipairs(rows1) do -- xdbag1: rows1 (was M.ROWS)
    local ry = y0 + M.ROW0 + (k - 1) * M.PITCH
    if k == u.sel then
      W.drawCapsule(f, d, 195, x0 + M.CAP_DX, ry, M.CAP_W, 255, true, now, ox0, oy0, s)
      local okC = pcall(require("src.xd.Xd10Menu").cursor, ui, ox0 + (x0 + M.CAP_DX + 3) * s, oy0 + (ry + 3) * s, (M.CAP_H - 6) * s) -- the root cursor as the bag's rows (Xd11Bag)
      if not okC then W.drawPart(f, d, 194, x0 + M.CSR_DX, ry + 5, 16, 16, wh, ox0, oy0, s) end
    end
    ui.g:text(0, M.label(f, M.TEXT[key], key:upper()), ox0 + (x0 + M.TEXT_DX) * s, oy0 + (ry + 3) * s, { scale = s, color = { 1, 1, 1, 1 } })
  end
  u.rects46 = { x = ox0 + x0 * s, y = oy0 + (y0 + M.ROW0) * s, pitch = M.PITCH * s, w = w * s }  return true
end

return M
