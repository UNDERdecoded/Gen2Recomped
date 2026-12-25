-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE PC (round 20, XD-MENUS) - the common script's use_pcbox -> native 38.38 (913).
--
-- From the disc (the player's cache): every word is start.dol's table - "PC" 15279, "ACCESS
-- WHICH SYSTEM?" 15280, POKéMON STORAGE 15281, ITEM STORAGE 15282, SAVE 15283, EXIT 15284;
-- the items: "What do you want to do?" 15286, Withdraw / Deposit / Toss Items 15287-15289,
-- Cancel 15290, "Withdraw how many?" 15293, "Toss out how many?" 15294, "Withdrew n x." 15299,
-- "Threw away n x." 15300, "That's much too important to toss out!" 15301; the boxes: "BOX n"
-- 15161, "Do what with x?" 15303, Move / Summary / Withdraw / Mark / Cancel / Deposit 15304-15309,
-- Release 15336, "Your party's full." 15312, "Deposit in which BOX?" 15315, "The BOX is full."
-- 15316, "That's your last POKéMON!" 15331, "Release this POKéMON?" 15332, "x was released."
-- 15333, "You can't release SHADOW POKéMON." 15335, "Party POKéMON" 15330. The box screen's
-- places from its windows' elements (0x80: the left panel x 0..214 - the picture 17..203 x
-- 78..250, the info 264..406 - the title bar y 32..74, the bottom bar y 404..430 with
-- "Party POKéMON" at x 277; 0x84: the party panel x 280..470 with six 78-px rings; 0x88: the
-- action window x 410..609, y 123..318, rows x 435 w 149 h 28 every 30, labels x 460).
-- XD keeps 8 boxes of 30 (RECONSTRUCTED: the box grid's own window is not read - 6 x 5 cells
-- in the right part; the wallpapers are pcbox_menu's uv_psc_boxbg, an atlas of 8 = one per box).

local M = { stats = { opened = 0, withdrawn = 0, deposited = 0, moved = 0, released = 0, itemsIn = 0, itemsOut = 0 } }

M.BOXES, M.SLOTS, M.COLS = 8, 30, 6
M.CONTINUE48 = true -- xd48m: B on the boxes asks "Continue BOX operations?" (15326) first
M.TOP_TEXT = { 15281, 15282, 15283, 15284 }
M.ITEM_TEXT = { 15287, 15288, 15289, 15290 }
M.ACT_BOX = { 15304, 15305, 15306, 15307, 15336, 15308 }
M.ACT_PARTY = { 15304, 15305, 15309, 15307, 15336, 15308 }
M.ACTION = { frame = { 410, 123, 199, 195 }, row = { 435, 131, 149, 28 }, csr = { 442, 137, 16 }, label = { 460, 136 }, pitch = 30 }
M.TOP = { frame = { 340, 90, 280, 160 }, row = { 364, 102, 232, 28 }, csr = { 370, 108, 16 }, label = { 392, 107 }, pitch = 34 }
M.GRID = { x = 236, y = 84, cw = 66, ch = 64 }
M.PIC = { 0, 74, 220, 176 } -- xd20 (r28 menus): window 0x80's picture box (0x1D8 x 4) where the member's 3D model stands
M.PARTY_RINGS = { { 294, 117 }, { 294, 201 }, { 378, 74 }, { 378, 158 }, { 378, 242 }, { 378, 326 } } -- 0x84's 78-px rings

local function H() return require("src.xd.Xd20Menu") end
local function wrap(i, n) return n > 0 and ((i - 1) % n + 1) or 1 end

-- the store (XdState): st.boxes = { { mons = { [1..30] = member } } x 8 }, st.pcItems = { [id] = n }
function M.store(bag)
  local sh = bag:shop()
  local st = sh and sh.s and sh.s.state or require("src.xd.XdState").get()
  st.boxes = st.boxes or {}
  for k = 1, M.BOXES do st.boxes[k] = st.boxes[k] or { mons = {} }; st.boxes[k].mons = st.boxes[k].mons or {} end
  st.pcItems = st.pcItems or {}
  return st
end

-- (pure) the first free slot of a box, nil when full
function M.freeSlot(box)
  for i = 1, M.SLOTS do if not box.mons[i] then return i end end
  return nil
end
-- (pure) withdraw slot i of box into party (max 6): true / "full"
function M.withdraw(box, i, party)
  local m = box.mons[i]
  if not m then return false end
  if #party >= 6 then return "full" end
  party[#party + 1] = m
  box.mons[i] = nil
  return true
end
-- (pure) deposit party member k into box: true / "last" / "full"
function M.deposit(party, k, box)
  if not party[k] then return false end
  if #party <= 1 then return "last" end
  local j = M.freeSlot(box)
  if not j then return "full" end
  box.mons[j] = table.remove(party, k)
  return true
end
-- (pure) release: false / "shadow" / "last" / true
function M.release(list, i, isParty)
  local m = list[i]
  if not m then return false end
  if m.shadow and not m.purified then return "shadow" end
  if isParty then
    if #list <= 1 then return "last" end
    table.remove(list, i)
  else list[i] = nil end
  return true
end

function M.open(bag)
  M.store(bag)
  bag.ui = { kind = "pc20", phase = "top", sel = 1, box = 1, cur = 1, area = "box", t49 = love and love.timer and love.timer.getTime() or 0 } -- xd49m: + t49 (the top page's fade in)
  M.stats.opened = M.stats.opened + 1
  return true
end

local function say(bag, id, vars, after)
  local u = bag.ui
  u.pages = H().fmt(H().sys(bag.f, id) or "", vars)
  u.after = after
end

function M.key(bag, key)
  local u = bag.ui
  local A = key == "return" or key == "space" or key == "z" or key == "kpenter"
  local B = key == "escape" or key == "backspace" or key == "x"
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  local left, right = key == "left" or key == "a", key == "right" or key == "d"
  local st = M.store(bag)
  local party = bag:party()
  local sh = bag:shop()
  if u.pages and u.after then
    if A or B then u.pages = nil; local a = u.after; u.after = nil; if a ~= true then u.phase = a end end
    return true
  end
  if u.ask then
    if up or down then u.ask.yes = not u.ask.yes; return true end
    if A or B then local yes, job, no48 = A and u.ask.yes, u.job, u.ask.no48; u.ask, u.job, u.pages = nil, nil, nil; if yes and job then job() end; if not yes and no48 then no48() end end -- xd48m: + no48 (the NO branch)
    return true
  end
  if u.phase == "top" then
    local T49 = require("src.xd.Xd49PcTop") -- xd49m: the top page's three rows (no SAVE: Dolphin g48pcm 241)
    if T49.ON and (up or down) then u.sel = T49.choice(wrap(T49.rowOf(u.sel) + (up and -1 or 1), #T49.MAP)); return true end
    if up then u.sel = wrap(u.sel - 1, 4) elseif down then u.sel = wrap(u.sel + 1, 4)
    elseif B or (A and u.sel == 4) then bag.ui = nil
    elseif A and u.sel == 1 then u.phase, u.cur, u.area = "box", 1, "box"
    elseif A and u.sel == 2 then u.phase, u.isel = "items", 1
    elseif A and u.sel == 3 then bag.ui = { kind = "save12", yes = true, back = u } end
    return true
  end
  if u.phase == "items" then
    if up then u.isel = wrap(u.isel - 1, 4) elseif down then u.isel = wrap(u.isel + 1, 4)
    elseif B or (A and u.isel == 4) then u.phase = "top"
    elseif A then u.phase, u.mode, u.li = "ilist", ({ "out", "in", "toss" })[u.isel], 1; u.itab = 1 end -- xd50m: + the first pocket
    return true
  end
  if u.phase == "ilist" or u.phase == "iqty" then
    local list = M.itemList(bag, u.mode)
    local n = #list + 1
    if u.phase == "iqty" then
      local q = u.qty
      local most = math.max(1, u.mode == "in" and (sh.st.bag[q.id] or 0) or (st.pcItems[q.id] or 0))
      if up then q.n = wrap(q.n + 1, most) elseif down then q.n = wrap(q.n - 1, most)
      elseif B then u.phase, u.pages = "ilist", nil
      elseif A then
        local name = sh:itemName(q.id)
        if u.mode == "out" then
          if (sh.st.bag[q.id] or 0) + q.n > 99 then say(bag, 15298, nil, "ilist")
          else st.pcItems[q.id] = (st.pcItems[q.id] or 0) - q.n; if st.pcItems[q.id] <= 0 then st.pcItems[q.id] = nil end
            sh:add(q.id, q.n); M.stats.itemsOut = M.stats.itemsOut + q.n; say(bag, 15299, { ["/"] = q.n, ["-"] = name }, "ilist") end
        elseif u.mode == "in" then
          sh:add(q.id, -q.n); st.pcItems[q.id] = (st.pcItems[q.id] or 0) + q.n; M.stats.itemsIn = M.stats.itemsIn + q.n
          u.phase, u.pages = "ilist", nil
        else
          st.pcItems[q.id] = (st.pcItems[q.id] or 0) - q.n; if st.pcItems[q.id] <= 0 then st.pcItems[q.id] = nil end
          say(bag, 15300, { ["/"] = q.n, ["-"] = name }, "ilist")
        end
        st.dirty = true
      end
      return true
    end
    if require("src.xd.Xd50Pc").key(bag, u, key) then return true end -- xd50m: left / right = the pocket
    if up then u.li = wrap(u.li - 1, n) elseif down then u.li = wrap(u.li + 1, n)
    elseif B or (A and u.li == n) then u.phase = "items"
    elseif A then
      local id = list[u.li]
      local it = bag:item(id)
      if u.mode == "toss" and it and (it.b == 5 or it.b == 6) then say(bag, 15301, nil, "ilist")
      else
        u.qty = { id = id, n = 1 }
        u.phase = "iqty"
        u.pages = H().fmt(H().sys(bag.f, u.mode == "toss" and 15294 or u.mode == "out" and 15293 or 15020) or H().pm(bag.f, 15020) or "")
      end
    end
    return true
  end
  -- the boxes
  local box = st.boxes[u.box]
  if u.phase == "act" then
    local labels = u.area == "party" and M.ACT_PARTY or M.ACT_BOX
    if up then u.asel = wrap(u.asel - 1, #labels) elseif down then u.asel = wrap(u.asel + 1, #labels)
    elseif B then u.phase = "box"
    elseif A then
      local what = labels[u.asel]
      u.phase = "box"
      if what == 15304 then u.held = { area = u.area, i = u.cur }
      elseif what == 15305 then bag.ui = { kind = "summary", mon = u.area == "party" and u.cur or 1, back = u, party20 = u.area ~= "party" and { box.mons[u.cur] } or nil }
      elseif what == 15306 then
        local r = M.withdraw(box, u.cur, party)
        if r == "full" then say(bag, 15312, nil, "box") elseif r then M.stats.withdrawn = M.stats.withdrawn + 1; st.dirty = true end
      elseif what == 15309 then
        local r = M.deposit(party, u.cur, box)
        if r == "last" then say(bag, 15331, nil, "box") elseif r == "full" then say(bag, 15316, nil, "box")
        elseif r then M.stats.deposited = M.stats.deposited + 1; st.dirty = true; u.cur = math.max(1, math.min(u.cur, #party)) end
      elseif what == 15336 then
        local list = u.area == "party" and party or box.mons
        local m = list[u.cur]
        if m and m.shadow and not m.purified then say(bag, 15335, nil, "box")
        elseif u.area == "party" and #party <= 1 then say(bag, 15331, nil, "box")
        elseif m then
          u.pages = H().fmt(H().sys(bag.f, 15332) or "")
          u.ask = { yes = false }
          local area, i = u.area, u.cur
          u.job = function()
            local r = M.release(area == "party" and party or box.mons, i, area == "party")
            if r == true then M.stats.released = M.stats.released + 1; st.dirty = true; say(bag, 15333, { ["2"] = m.name or "?" }, "box") end
          end
        end
      end
    end
    return true
  end
  if u.phase == "box" then
    local n = u.area == "party" and math.max(1, #party) or M.SLOTS
    if key == "q" or key == "pageup" then u.box = wrap(u.box - 1, M.BOXES); return true end
    if key == "e" or key == "pagedown" then u.box = wrap(u.box + 1, M.BOXES); return true end
    if key == "tab" or key == "p" then u.area = u.area == "party" and "box" or "party"; u.cur = 1; return true end
    if u.area == "box" then
      if left then u.cur = wrap(u.cur - 1, n) elseif right then u.cur = wrap(u.cur + 1, n)
      elseif up then u.cur = wrap(u.cur - M.COLS, n) elseif down then u.cur = wrap(u.cur + M.COLS, n) end
    else
      if up or left then u.cur = wrap(u.cur - 1, n) elseif down or right then u.cur = wrap(u.cur + 1, n) end
    end
    if B then
      if u.held then u.held = nil elseif u.area == "party" then u.area, u.cur = "box", 1
      elseif M.CONTINUE48 then u.pages = H().fmt(H().sys(bag.f, 15326) or ""); u.ask = { yes = true, cont49 = true, no48 = function() u.phase, u.sel = "top", 1 end } -- xd48m: "Continue BOX operations?" YES / NO (Dolphin g48pcm 1321 .. 1621: NO -> the PC's menu); xd49m: cont49 = Xd49Pc's small Yes / No + line box
      else u.phase, u.sel = "top", 1 end
      return true
    end
    if A then
      local list = u.area == "party" and party or box.mons
      if u.held then -- place / shift
        local h = u.held
        local from = h.area == "party" and party or st.boxes[h.box or u.box].mons
        local a = from[h.i]
        if a then
          if h.area == "party" and u.area ~= "party" and #party <= 1 then say(bag, 15331, nil, "box")
          else
            local b = list[u.cur]
            if u.area == "party" and not b then list[#list + 1] = a; if h.area == "party" then table.remove(from, h.i) else from[h.i] = nil end
            else
              list[u.cur] = a
              if h.area == "party" then if b then from[h.i] = b else table.remove(from, h.i) end else from[h.i] = b end
            end
            M.stats.moved = M.stats.moved + 1
            st.dirty = true
          end
        end
        u.held = nil
        return true
      end
      if list[u.cur] then u.phase, u.asel = "act", 1 end
    end
    if u.held and not u.held.box then u.held.box = u.box end
    return true
  end
  return true
end

-- the item lists: out / toss = the PC's items, in = the bag's (sorted by id)
function M.itemList(bag, mode)
  do local X50 = require("src.xd.Xd50Pc"); if X50.ON and bag.ui and bag.ui.kind == "pc20" then local l50 = X50.list(bag, mode); if l50 then return l50 end end end -- xd50m: the chosen pocket's (Dolphin g49item)
  local st = M.store(bag)
  local src = mode == "in" and bag:shop().st.bag or st.pcItems
  local out = {}
  for id, n in pairs(src) do if n > 0 then out[#out + 1] = id end end
  table.sort(out)
  return out
end

-- ---- drawing ------------------------------------------------------------------------------------
-- a picture of an imported menu archive (XdUiImport's xd_ui4/<archive>/<name>.gtx)
function M.pic(ui, archive, name)
  ui.p20 = ui.p20 or {}
  local k = archive .. "/" .. name
  if ui.p20[k] ~= nil then return ui.p20[k] or nil end
  local ok, doc = pcall(ui.f.cache.loadLua, ui.f.cache, require("src.xd.XdUiImport").PATH)
  local rel = ok and doc and doc[archive] and doc[archive][name]
  local raw = rel and ui.f.cache:read(rel)
  local okD, rgba, w, h = false, nil, nil, nil
  if raw then okD, rgba, w, h = pcall(require("src.xd.XdGtx").decode, raw) end
  if not (okD and rgba) then ui.p20[k] = false; return nil end
  local data = love.image.newImageData(w, h, "rgba8", rgba)
  ui.p20[k] = { data = data, img = love.graphics.newImage(data), w = w, h = h }
  return ui.p20[k]
end
local function face(ui, m, cx, cy, r)
  local okF, img = pcall(require("src.xd.XdBattleHud").face, { f = ui.f, _faces8 = ui.faces11 or {} }, m.species, m) -- xd38m: + the member (XD001's dark face)
  if not (okF and img) then return end
  local iw = math.min(img:getWidth(), img:getHeight())
  if img:getWidth() == img:getHeight() and iw >= 84 then iw = iw / 2 end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, love.graphics.newQuad(0, 0, iw, iw, img:getWidth(), img:getHeight()), cx - r, cy - r, 0, 2 * r / iw, 2 * r / iw)
end

function M.draw(ui, bag, L)
  local u = bag.ui
  u.drew50 = nil -- xd50m
  local f = ui.f
  local g = love.graphics
  local Hm = H()
  local ox, oy, s = Hm.view(L)
  local function X(v) return ox + v * s end
  local function Y(v) return oy + v * s end
  local function say(t, x, y, sc, col) ui.g:text(0, tostring(t), X(x), Y(y), { scale = (sc or 0.9) * s, color = col or { 1, 1, 1, 1 } }) end
  local st = M.store(bag)
  local party = bag:party()
  local sh = bag:shop()
  local function sys(id, fb) return Hm.label(f, id, fb) end
  if (u.phase == "top" or u.phase == "items") and not u.pages and (function() local ok, d = pcall(require("src.xd.Xd49PcTop").draw, ui, f, u, ox, oy, s); return ok and d end)() then -- xd49m: the full-screen "PC -PERSONAL COMPUTER-" page (Dolphin g48pcm 241)
  elseif u.phase == "top" or u.phase == "items" then
    -- the title plate "PC" + the question in the talk box + the window
    Hm.frame(s, X(30), Y(40), 160 * s, 44 * s, 14)
    say(sys(15279, "PC"), 56, 49, 1.0)
    local E = M.TOP
    local ids = u.phase == "top" and M.TOP_TEXT or M.ITEM_TEXT
    local labels = {}
    for i, id in ipairs(ids) do labels[i] = sys(id, "?") end
    local fr = { E.frame[1], E.frame[2], E.frame[3], (#labels - 1) * E.pitch + 52 }
    Hm.rowsWindow(ui, { frame = fr, row = E.row, csr = E.csr, label = E.label, pitch = E.pitch }, labels, u.phase == "top" and u.sel or u.isel, ox, oy, s)
    if not u.pages then Hm.talk(ui, Hm.fmt(Hm.sys(f, u.phase == "top" and 15280 or 15286) or "")[1], ox, oy, s) end
  elseif (u.phase == "ilist" or u.phase == "iqty") and (function() local ok, d = pcall(require("src.xd.Xd50Pc").draw, ui, bag, L, ox, oy, s); u.drew50 = ok and d or nil; return u.drew50 end)() then -- xd50m: the bag's pocket view over the circuits (Dolphin g49item f760)
  elseif u.phase == "ilist" or u.phase == "iqty" then
    local list = M.itemList(bag, u.mode)
    Hm.frame(s, X(30), Y(40), 328 * s, 400 * s, 12)
    local n = #list + 1
    local first = math.max(1, math.min((u.li or 1) - 5, n - 11))
    for i = first, math.min(n, first + 11) do
      local y = 56 + (i - first) * 30
      local id = list[i]
      if i == u.li then
        g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.5 * s); g.rectangle("line", X(44), Y(y), 300 * s, 26 * s, 13 * s, 13 * s); g.setLineWidth(1)
        require("src.xd.Xd10Menu").cursor(ui, X(47), Y(y + 3), 20 * s)
      end
      if id then
        say(sh:itemName(id), 68, y + 2)
        local q = "x" .. tostring(u.mode == "in" and (sh.st.bag[id] or 0) or (st.pcItems[id] or 0))
        ui.g:text(0, q, X(332) - ui.g:textWidth(0, q) * 0.9 * s, Y(y + 2), { scale = 0.9 * s, color = { 1, 1, 1, 1 } })
      else say(sys(15290, "Cancel"), 68, y + 2) end
    end
    if u.phase == "iqty" then
      Hm.frame(s, X(400), Y(264), 210 * s, 64 * s, 12)
      say(("x%02d"):format(u.qty.n), 420, 284, 1.0)
    end
  else
    -- the box screen: the left panel, the title bar, the wallpaper + grid, the bottom bar
    local box = st.boxes[u.box]
    pcall(require("src.xd.Xd48Pc").backdrop, ui, ox, oy, s) -- xd48m: the black + circuits ground (Dolphin g48pcm), not the field
    local m49 = (u.area == "party" and party or box.mons)[u.cur] -- xd49m
    local okS49, skip49 = pcall(require("src.xd.Xd49Pc").skip, m49 ~= nil) -- xd49m: no item icon / marks unless shown (Dolphin g48pcm 421 / 1081)
    local drewM27 = (function() local ok, d = pcall(require("src.xd.Xd27Pc").main, f, ox, oy, s, okS49 and skip49 or nil); return ok and d end)() -- xd20 (r27 menus): window 0x80 from its elements (Xd27Pc)
    if drewM27 then pcall(require("src.xd.Xd48Pc").picture, ui, ox, oy, s); pcall(require("src.xd.Xd49Pc").blackColumn, ox, oy, s) end -- xd48m: the picture box's black + stripes (Dolphin g48pcm); xd49m: + the black column under it
    if not drewM27 then
    Hm.frame(s, X(0), Y(74), 214 * s, 332 * s, 8)
    Hm.frame(s, X(0), Y(32), 230 * s, 42 * s, 12)
    end
    if not drewM27 then say(Hm.flat(Hm.sys(f, 15161) or "BOX \0014", { ["4"] = u.box }), 24, 42, 1.0) end -- xd20 (r27 menus): 0x80's title is its picture 0x1E4; the box's name sits in 0x82's field
    local wall = M.pic(ui, "pcbox_menu", "uv_psc_boxbg")
    local gx, gy = M.GRID.x, M.GRID.y
    local drew27 = (function() -- xd20 (r27 menus): window 0x82 from its elements (Xd27Pc); the measured grid below stays the fallback
      local wq
      if wall then local cw, ch = wall.w / 4, wall.h / 2; local c, r = (u.box - 1) % 4, math.floor((u.box - 1) / 4) % 2; wq = { img = wall.img, quad = g.newQuad(c * cw, r * ch, cw, ch, wall.w, wall.h), cw = cw, ch = ch } end
      local held = u.held and u.held.area == "box" and (u.held.box or u.box) == u.box and u.held.i or nil
      local hm = u.held and (u.held.area == "party" and party or st.boxes[u.held.box or u.box].mons)[u.held.i] or nil
      local ok, d = pcall(require("src.xd.Xd27Pc").box, ui, f, ox, oy, s, { box = u.box, name = Hm.flat(Hm.sys(f, 15161) or "BOX \0014", { ["4"] = u.box }), wall = wq, mons = box.mons,
        cur = (u.area == "box" and u.phase ~= "party") and u.cur or nil, hide = held, face = function(m, cx, cy, r) face(ui, m, cx, cy, r) end, heldFace = hm })
      return ok and d
    end)()
    if drew27 then -- xd20 (r27 menus)
    elseif wall then -- the atlas holds the 8 boxes' wallpapers, 4 x 2: box k's cell
      local cw, ch = wall.w / 4, wall.h / 2
      local c, r = (u.box - 1) % 4, math.floor((u.box - 1) / 4) % 2
      g.setColor(1, 1, 1, 1)
      g.draw(wall.img, g.newQuad(c * cw, r * ch, cw, ch, wall.w, wall.h), X(gx - 6), Y(gy - 10), 0, (M.COLS * M.GRID.cw + 12) * s / cw, (5 * M.GRID.ch + 20) * s / ch)
    else Hm.frame(s, X(gx - 6), Y(gy - 10), (M.COLS * M.GRID.cw + 12) * s, (5 * M.GRID.ch + 20) * s, 8) end
    for i = 1, drew27 and 0 or M.SLOTS do -- xd20 (r27 menus): the measured cells only without window 0x82
      local c, r = (i - 1) % M.COLS, math.floor((i - 1) / M.COLS)
      local cx, cy = gx + c * M.GRID.cw + M.GRID.cw / 2, gy + r * M.GRID.ch + M.GRID.ch / 2
      g.setColor(0, 0, 0, 0.45); g.circle("fill", X(cx), Y(cy), 26 * s)
      local m = box.mons[i]
      local held = u.held and u.held.area == "box" and u.held.i == i and (u.held.box or u.box) == u.box
      if m and not held then face(ui, m, X(cx), Y(cy), 24 * s) end
      if u.area == "box" and u.cur == i and u.phase ~= "party" then
        g.setColor(1, 0.2, 0.15, 1); g.setLineWidth(3 * s); g.circle("line", X(cx), Y(cy), 28 * s); g.setLineWidth(1)
        if u.held then local hm = (u.held.area == "party" and party or st.boxes[u.held.box or u.box].mons)[u.held.i]; if hm then face(ui, hm, X(cx + 10), Y(cy - 18), 20 * s) end end
      end
    end
    -- the selected member's info (left panel)
    local list = u.area == "party" and party or box.mons
    local m = list[u.cur]
    if m then
      -- xd20 (r28 menus): USER BUG - the PC showed a 2D face; the game shows the member's live 3D model in the
      -- picture box (0x80's four 0x1D8 quarters: 0 .. 220 x 74 .. 250), as the summary does (Xd11Summary.drawModel:
      -- the .pkx model, its idle clip, framed from its box); the face only when no model loads
      local okM, drewM = false, false
      if M.MODEL3D ~= false then okM, drewM = pcall(require("src.xd.Xd11Summary").drawModel, bag, m, X(M.PIC[1]), Y(M.PIC[2]), M.PIC[3] * s, M.PIC[4] * s) end
      M.stats.models = (M.stats.models or 0) + ((okM and drewM) and 1 or 0)
      if not (okM and drewM) then face(ui, m, X(110), Y(164), 70 * s) end
      local okI49, drewI49 = pcall(require("src.xd.Xd49Pc").info, ui, f, m, ox, oy, s, sh) -- xd49m: badge / nickname / species / Lv / held item from 0x80's elements (Dolphin g48pcm 1081)
      if not (okI49 and drewI49) then
      say(m.name or "?", 30, 269, 0.9)
      do local gm = require("src.xd.Xd11Summary").gender(nil, m); if gm == "m" or gm == "f" then say(gm == "m" and "\226\153\130" or "\226\153\128", 154, 268, 0.9, gm == "m" and { 0.3, 0.55, 1, 1 } or { 1, 0.45, 0.6, 1 }) end end -- xd20 (r30 menus): 0x80's element 0x5C2 (154, 268, 19 x 18): 0x80058160 -> 0x9C5 (male) / 0x9C6 (female) / none, the member's gender (r29's roll)
      say("Lv " .. tostring(m.level or "?"), 30, 291, 0.9)
      local it = m.item and m.item ~= 0 and sh:itemName(m.item) or Hm.flat(Hm.pm(f, 15386) or "None")
      say(it, 30, 313, 0.85, { 1, 0.75, 0.2, 1 })
      end -- xd49m
    end
    -- the bottom bar: "Party POKéMON"
    if not drewM27 then Hm.frame(s, X(222), Y(406), 196 * s, 40 * s, 14) end -- xd20 (r27 menus): 0x80's own bottom bar otherwise
    say(sys(15330, "Party POKéMON"), drewM27 and 277 or 240, drewM27 and 419 or 415, 0.85, u.area == "party" and { 1, 0.75, 0.2, 1 } or { 1, 1, 1, 1 }) -- xd20 (r27 menus): at 0x80's text element (277, 419)
    if drewM27 then pcall(function() local t = sys(15318, "Cancel"); say(t, 531 - ui.g:textWidth(0, t) * 0.85 / 2, 419, 0.85) end) end -- xd48m: the right capsule's "Cancel" (Dolphin g48pcm 421)
    local drewP27 = u.area == "party" and (function() local ok, d = pcall(require("src.xd.Xd27Pc").party, ui, f, ox, oy, s, { party = party, cur = u.cur, hide = u.held and u.held.area == "party" and u.held.i or nil, face = function(m, cx, cy, r) face(ui, m, cx, cy, r) end, label = sys(15330, "Party POKéMON"), cancel = sys(15318, "Cancel") }); return ok and d end)() -- xd20 (r27 menus): window 0x84 from its elements (Xd27Pc); xd20 (r28 menus): + the bottom plate's "Cancel"
    if u.area == "party" and not drewP27 then -- the party panel (window 0x84)
      Hm.frame(s, X(280), Y(34), 190 * s, 420 * s, 12)
      for k, p in ipairs(M.PARTY_RINGS) do
        local cx, cy = p[1] + 39, p[2] + 39
        g.setColor(0, 0, 0, 0.6); g.circle("fill", X(cx), Y(cy), 36 * s)
        local pm = party[k]
        if pm and not (u.held and u.held.area == "party" and u.held.i == k) then face(ui, pm, X(cx), Y(cy), 32 * s) end
        if u.cur == k then g.setColor(1, 0.2, 0.15, 1); g.setLineWidth(3 * s); g.circle("line", X(cx), Y(cy), 38 * s); g.setLineWidth(1) end
      end
    end
    if u.phase == "act" then
      local labels = {}
      for i, id in ipairs(u.area == "party" and M.ACT_PARTY or M.ACT_BOX) do labels[i] = sys(id, "?") end
      Hm.rowsWindow(ui, { frame = { 410, 123, 199, (#labels - 1) * M.ACTION.pitch + 52 }, row = M.ACTION.row, csr = M.ACTION.csr, label = M.ACTION.label, pitch = M.ACTION.pitch }, labels, u.asel, ox, oy, s)
      if not u.pages and m then Hm.talk(ui, Hm.fmt(Hm.sys(f, 15303) or "", { ["2"] = m.name or "?" })[1], ox, oy, s) end
    end
  end
  if u.ask and u.ask.cont49 and (function() local ok, d = pcall(require("src.xd.Xd49Pc").continueBox, ui, f, u.ask.yes, u.pages and u.pages[1], ox, oy, s); return ok and d end)() then return true end -- xd49m: "Continue BOX operations?" (Dolphin g48pcm 1381)
  if u.pages and u.pages[1] and not u.drew50 then Hm.talk(ui, u.pages[1], ox, oy, s) end -- xd50m: not over the pocket view (its help window holds the line)
  if u.ask then Hm.yesNo(ui, f, u.ask.yes, ox, oy, s, u.ask) end -- xd20 (r21 menus): + the state (window 0x35 from its own data)
  return true
end

return M
