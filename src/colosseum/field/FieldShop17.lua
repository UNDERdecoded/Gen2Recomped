-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE MART AND THE PC ON THE GAME'S WINDOWS (round 17), over field/FieldShop.
--
-- FROM THE GAME'S CODE (start.dol; FORMATS.md "The mart and the PC"):
--   * the mart: pocket_menu's script runs native 26 (0x8002D5D4) for a mart
--     (native 25 stores which). It opens window 0x62 (BUY / SELL / QUIT:
--     pocket_menu 11068-11070 at 100,60 + 30k); BUY runs 0x60 (the list:
--     the bag's panel, cursor bar and description box, a money box at
--     20,102 235 x 77 and the title box) and 0x61 (the quantity: two digit
--     boxes, the up / down marks, the total's text box 92,273 132 x 19);
--     SELL runs the bag's window 0x59 (its money box shows in this mode 3).
--   * the PC: pcbox_menu's script (scene 0x391) waits 0.6 s and runs native
--     24 (0x8003842C): windows 0x18 (a full-screen gradient: callback
--     0x80037300 draws GX vertex colours 0x003B6D -> 0x489CEC), 0x1E / 0x1F
--     (two large discs), 0x1A (the top bar, PC 7001), 0x1B (the bottom bar),
--     0x19 (the help line), 0x20-0x23 (pictures), then 0x1D: POKeMON Storage /
--     Item Storage / Save / Exit (common 7003-7006, four 247 x 35 buttons
--     stepped 10 right and 55 down). Item Storage runs 0x24 (Withdraw /
--     Deposit / Toss / Exit: 7010-7012, 7006) and 0x25 (the item box: the
--     bag's list panel, its description box, the box's title).
-- The PC scene's model is pcbox_menu's "savor" (one 149-frame clip): drawn
-- here through the field's skinned mesh into a small canvas on the right.
-- RECONSTRUCTED: the savor's place and camera (the scene's own camera is
-- not read), the choice pointer (its sprite names a texture of id 0x31A the
-- cache does not name: the field menu's hand stands in), the sell price
-- (half the price: the Gen 3 rule), the money / count boxes' contents (by
-- their labels: "Quantity held" 11054), the item box's size (no limit),
-- POKeMON Storage (a note: the box screens are not ported).

local GameUi = require("src.colosseum.field.GameUi")
local GameWindows = require("src.colosseum.field.GameWindows")

local M = {}
M.DISABLE = false
M.MSG_HELLO7, M.MSG_AGAIN7 = 15009, 15006 -- uifx1 r7: the clerk's lines beside the menu (pocket_menu text)
M.MENU_FRAME7 = true
M.PC_WHEEL7 = true -- uifx1 r7: the PC's main page shows the icon wheel (UiFx1Msg.drawPcWheel); false = the PC model
M.PC_DIM7 = { 70 / 255, 143 / 255, 180 / 255, 1 } -- uifx1 r7: the PC main page's other rows (Dolphin m7pc, sampled) -- uifx1 r7: BUY / SELL / QUIT in the framed window (UiFx1Msg.drawMartMenu); false = the old box
M.MART_MENU, M.MART_LIST, M.MART_QTY, M.BAG = 0x62, 0x60, 0x61, 0x59
M.PC_FILL, M.PC_HELP, M.PC_TOP, M.PC_BOTTOM, M.PC_MAIN, M.PC_ITEMS, M.PC_BOX = 0x18, 0x19, 0x1A, 0x1B, 0x1D, 0x24, 0x25
M.PC_DISCS = { 0x1E, 0x1F }
M.PC_PICS = { 0x20, 0x21, 0x22, 0x23 }
M.ROW_H, M.ROWS = 31, 9            -- 0x800166BC: the bar's y = 149 + 31 k (the list callbacks)
M.WHITE, M.GOLD, M.GREY = { 1, 1, 1, 1 }, { 1, 0.86, 0.35, 1 }, { 0.5, 0.5, 0.5, 1 }
M.SHADOW = { 0, 0, 0, 0.6 }
M.GRAD_TOP, M.GRAD_BOTTOM = { 0x00 / 255, 0x3B / 255, 0x6D / 255 }, { 0x48 / 255, 0x9C / 255, 0xEC / 255 }
M.HELD_NAME = true -- uifx1
M.TEXT = { BUY = 11068, SELL = 11069, QUIT = 11070, HELD = 11054, QUIT_SHOP = 11053, SELL_HOW = 11033,
  PC = 7001, PC_ASK = 7002, PC_MAIN = { 7003, 7004, 7005, 7006 }, PC_ITEMS = { 7010, 7011, 7012, 7006 },
  PC_WHAT = 7009, PC_CANCEL = 7015, PC_BACK = 7016, PC_HOW = 7018, PC_SAVE_ASK = 7007, STORE_HOW = 11048 }
M.stats = { purchases = 0, sold = 0, deposits = 0, withdrawals = 0, tossed = 0, pcModelMs = 0 }

local A = { ["return"] = true, space = true, z = true, kpenter = true }
local B = { escape = true, backspace = true, x = true }

-- coordfix marttap: false = the old "any tap is A"
M.TAP_ROWS = true
-- are the on-screen A / B / stick up? (front/Input13)
function M.padUp()
  local I = package.loaded["src.colosseum.front.Input13"]
  local ok, on = pcall(function() return I and I.overlayShown() end)
  return ok and on == true
end

local function clean(s) return ((s or ""):gsub("\1%z", " "):gsub("\1.", ""):gsub("[%z\2-\31]", "")) end

function M.install(S)
  local oOpen, oOpenPC, oKey, oDraw, oTouch, oSave, oLoad = S.open, S.openPC, S.keypressed, S.draw, S.touchpressed, S.save, S.load

  local function wins(self)
    if M.DISABLE then return nil end
    local W = GameWindows.get(self.f)
    local ui = GameUi.get(self.f)
    if W and ui and W:window(M.MART_LIST) and W:window(M.PC_MAIN) then return W, ui end
    return nil
  end
  local function bag(self) return self.f.bag end
  local function text(self, id, fb)
    local b = bag(self)
    local s = b and (b:pocketText(id, nil) or b:common(id, nil))
    if type(s) ~= "string" then local c = self:common(); s = c and c[id] end
    return type(s) == "string" and clean(s) or (fb or "")
  end
  local function money(n)
    local s = tostring(math.floor(n or 0))
    local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return "$" .. out:gsub("^,", "") -- '$' is the fonts' POKe-dollar glyph
  end
  M.money = money
  M.PRICE_SIGN_DX = 69 -- uifx1 r7: the list's POKe-dollar sign 69 px left of the price's right edge (Dolphin c9: sign 529, digits end 598)
  -- the window's own sound set (FieldPartyActions.sound: the window row's byte 0 & 7)
  local function sound(self, what)
    local W = GameWindows.get(self.f)
    local u = self.ui
    if not (W and u) then return end
    local id = u.kind == "pc" and M.PC_MAIN or (u.stage == "sell" and M.BAG or M.MART_LIST)
    pcall(require("src.colosseum.field.FieldPartyActions").sound, { f = self.f }, W, id, what)
    M.stats.sounds = (M.stats.sounds or 0) + 1
  end

  -- ---- the PC's item box (saved with the field state) ----------------------------------
  function S:pcItems()
    self.st.pcItems = self.st.pcItems or {}
    return self.st.pcItems
  end
  function S:pcList()
    local out = {}
    for id, n in pairs(self:pcItems()) do if n > 0 then out[#out + 1] = id end end
    table.sort(out)
    return out
  end
  function S:save()
    local ok = oSave(self)
    -- round 17: the PC's item box in its own small file next to the field state
    if love and love.filesystem then
      pcall(love.filesystem.write, M.PC_FILE, S.serialize({ version = 1, items = self.st.pcItems or {} }))
    end
    return ok
  end
  M.PC_FILE = "colosseum_pc_items.lua"
  function S:load(withFlags)
    local r = oLoad(self, withFlags)
    if love and love.filesystem then
      local ok, src = pcall(love.filesystem.read, M.PC_FILE)
      local chunk = ok and type(src) == "string" and loadstring(src)
      if chunk then
        setfenv(chunk, {})
        local ok2, doc = pcall(chunk)
        if ok2 and type(doc) == "table" and type(doc.items) == "table" then
          self.st.pcItems = {}
          for k, v in pairs(doc.items) do if type(k) == "number" and type(v) == "number" and v > 0 then self.st.pcItems[k] = v end end
        end
      end
    end
    return r
  end

  -- ---- opening ------------------------------------------------------------------------------
  function S:open(th, kind, data)
    local r = oOpen(self, th, kind, data)
    if kind == "mart" and self.ui then self.ui.stage, self.ui.msel = "menu", 1 end
    return r
  end
  function S:openPC()
    local r = oOpenPC(self)
    if self.ui then self.ui.stage, self.ui.msel, self.ui.t0 = "main", 1, love.timer.getTime() end
    return r
  end

  -- ---- input ----------------------------------------------------------------------------------
  local function wrap(v, n) return (v - 1) % math.max(1, n) + 1 end

  local function martKey(self, u, key)
    local st = u.stage
    if st == "menu" then
      if key == "up" or key == "w" then u.msel = wrap(u.msel - 1, 3); sound(self, "move")
      elseif key == "down" or key == "s" then u.msel = wrap(u.msel + 1, 3); sound(self, "move")
      elseif B[key] or (A[key] and u.msel == 3) then sound(self, "cancel"); self:close()
      elseif A[key] and u.msel == 1 then u.stage, u.sel, u.top, u.note = "buy", 1, 1, nil; sound(self, "decide")
      elseif A[key] and u.msel == 2 then u.stage, u.tab, u.sel, u.top, u.note = "sell", 1, 1, 1, nil; sound(self, "decide") end
      return true
    end
    if st == "buy" then
      local n = #u.list
      if key == "up" or key == "w" then u.sel = wrap(u.sel - 1, n + 1); u.note = nil; sound(self, "move")
      elseif key == "down" or key == "s" then u.sel = wrap(u.sel + 1, n + 1); u.note = nil; sound(self, "move")
      elseif B[key] or (A[key] and u.sel > n) then if u.coupon9 then sound(self, "cancel"); self:close(); return true end; u.stage = "menu"; sound(self, "cancel") -- front r9: a coupon exchange has no BUY / SELL menu (front/Coupon9)
      elseif A[key] then
        local id = u.list[u.sel]
        if self:price(id) > (self.funds and self:funds() or self.st.money) then u.note = u.coupon9 and "You don't have enough POKe COUPONS." or "You don't have enough money."; sound(self, "cancel") -- front r9: coupons on a coupon mart
        else u.stage, u.qty = "qty", 1; sound(self, "decide") end
      end
      return true
    end
    if st == "qty" or st == "sellqty" then
      local selling = st == "sellqty"
      local id = selling and u.sellId or u.list[u.sel]
      local unit = selling and math.floor(self:price(id) / 2) or self:price(id)
      local maxQ = selling and math.min(99, self.st.bag[id] or 0)
        or math.max(1, math.min(S.MAX_QTY, math.floor((self.funds and self:funds() or self.st.money) / math.max(1, unit)))) -- front r9: coupons on a coupon mart
      if key == "up" or key == "w" then u.qty = wrap(u.qty + 1, maxQ); sound(self, "move")
      elseif key == "down" or key == "s" then u.qty = wrap(u.qty - 1, maxQ); sound(self, "move")
      elseif key == "right" or key == "d" then u.qty = math.min(maxQ, u.qty + 10); sound(self, "move")
      elseif key == "left" or key == "a" then u.qty = math.max(1, u.qty - 10); sound(self, "move")
      elseif B[key] then u.stage = selling and "sell" or "buy"; sound(self, "cancel")
      elseif A[key] then
        if selling then
          self:add(id, -u.qty)
          self.st.money = self.st.money + unit * u.qty
          M.stats.sold = M.stats.sold + 1
          u.note = ("Sold %s x%d for %s."):format(self:itemName(id), u.qty, money(unit * u.qty))
          u.stage = "sell"
          self:save()
        else
          local ok, why = self:buy(id, u.qty)
          if ok then M.stats.purchases = M.stats.purchases + 1; self:save() end
          u.note = ok and ("Bought %s x%d for %s."):format(self:itemName(id), u.qty, require("src.colosseum.front.Coupon9").unit(self, self:price(id) * u.qty) or money(self:price(id) * u.qty)) or why -- front r9
          u.stage = "buy"
        end
        sound(self, "decide")
      end
      return true
    end
    if st == "sell" then
      local b = bag(self)
      local list = b and b:tabItems(u.tab) or {}
      local n = #list
      if key == "left" or key == "a" then u.tab, u.sel = wrap(u.tab - 1, 5), 1; sound(self, "move")
      elseif key == "right" or key == "d" then u.tab, u.sel = wrap(u.tab + 1, 5), 1; sound(self, "move")
      elseif key == "up" or key == "w" then u.sel = wrap(u.sel - 1, n + 1); u.note = nil; sound(self, "move")
      elseif key == "down" or key == "s" then u.sel = wrap(u.sel + 1, n + 1); u.note = nil; sound(self, "move")
      elseif B[key] or (A[key] and u.sel > n) then u.stage = "menu"; sound(self, "cancel")
      elseif A[key] then
        local id = list[u.sel]
        local it = b:item(id)
        if not it or (it.b or 0) >= 5 or self:price(id) <= 1 then u.note = "That can't be sold."; sound(self, "cancel")
        else u.stage, u.sellId, u.qty = "sellqty", id, 1; sound(self, "decide") end
      end
      return true
    end
    return false
  end

  local function pcKey(self, u, key)
    local st = u.stage
    if st == "main" or st == "items" then
      local n = 4
      if key == "up" or key == "w" then u.msel = wrap(u.msel - 1, n); sound(self, "move")
      elseif key == "down" or key == "s" then u.msel = wrap(u.msel + 1, n); sound(self, "move")
      elseif B[key] or (A[key] and u.msel == 4) then
        sound(self, "cancel")
        if st == "items" then u.stage, u.msel = "main", 2 else self:close() end
      elseif A[key] and st == "main" then
        sound(self, "decide")
        if u.msel == 1 then u.note = "The POKeMON boxes are not ported yet."
        elseif u.msel == 2 then u.stage, u.msel, u.note = "items", 1, nil
        elseif u.msel == 3 then self:save(); u.note = "The game was saved." end
      elseif A[key] and st == "items" then
        sound(self, "decide")
        u.mode = ({ "withdraw", "deposit", "toss" })[u.msel]
        u.stage, u.sel, u.tab, u.note = "box", 1, 1, nil
      end
      return true
    end
    if st == "box" then
      local list
      local b = bag(self)
      if u.mode == "deposit" then list = b and b:tabItems(u.tab) or {} else list = self:pcList() end
      local n = #list
      if (key == "left" or key == "a") and u.mode == "deposit" then u.tab, u.sel = wrap(u.tab - 1, 5), 1; sound(self, "move")
      elseif (key == "right" or key == "d") and u.mode == "deposit" then u.tab, u.sel = wrap(u.tab + 1, 5), 1; sound(self, "move")
      elseif key == "up" or key == "w" then u.sel = wrap(u.sel - 1, n + 1); u.note = nil; sound(self, "move")
      elseif key == "down" or key == "s" then u.sel = wrap(u.sel + 1, n + 1); u.note = nil; sound(self, "move")
      elseif B[key] or (A[key] and u.sel > n) then u.stage = "items"; sound(self, "cancel")
      elseif A[key] then
        local id = list[u.sel]
        local it = b and b:item(id)
        if u.mode == "deposit" and it and (it.b or 0) >= 5 then u.note = "Key items stay in the bag."; sound(self, "cancel")
        else u.stage, u.boxId, u.qty = "boxqty", id, 1; sound(self, "decide") end
      end
      return true
    end
    if st == "boxqty" then
      local id = u.boxId
      local have = u.mode == "deposit" and (self.st.bag[id] or 0) or (self:pcItems()[id] or 0)
      local maxQ = math.max(1, math.min(99, have))
      if key == "up" or key == "w" then u.qty = wrap(u.qty + 1, maxQ); sound(self, "move")
      elseif key == "down" or key == "s" then u.qty = wrap(u.qty - 1, maxQ); sound(self, "move")
      elseif key == "right" or key == "d" then u.qty = math.min(maxQ, u.qty + 10); sound(self, "move")
      elseif key == "left" or key == "a" then u.qty = math.max(1, u.qty - 10); sound(self, "move")
      elseif B[key] then u.stage = "box"; sound(self, "cancel")
      elseif A[key] then
        local box = self:pcItems()
        local q = math.min(u.qty, have)
        if u.mode == "deposit" then
          self:add(id, -q); box[id] = (box[id] or 0) + q
          M.stats.deposits = M.stats.deposits + 1
          u.note = ("Stored %s x%d in the PC."):format(self:itemName(id), q)
        elseif u.mode == "withdraw" then
          box[id] = (box[id] or 0) - q; if box[id] <= 0 then box[id] = nil end
          self:add(id, q)
          M.stats.withdrawals = M.stats.withdrawals + 1
          u.note = ("Withdrew %s x%d."):format(self:itemName(id), q)
        else
          box[id] = (box[id] or 0) - q; if box[id] <= 0 then box[id] = nil end
          M.stats.tossed = M.stats.tossed + 1
          u.note = ("Threw away %s x%d."):format(self:itemName(id), q)
        end
        self:save()
        u.stage = "box"
        sound(self, "decide")
      end
      return true
    end
    return false
  end

  function S:keypressed(key)
    local u = self.ui
    if u and wins(self) then
      if u.kind == "mart" and u.stage and martKey(self, u, key) then return true end
      if u.kind == "pc" and u.stage and pcKey(self, u, key) then return true end
    end
    return oKey(self, key)
  end

  -- coordfix marttap: a tap acts on what it lands on. BUY / SELL / QUIT: the row. A list: the row is chosen, a tap on
  -- the chosen row is A. Anywhere else, and in the "how many" window: nothing while the touch controls are up (their A
  -- and B are there); without them the window is A and a tap outside is B, so the shop can always be left.
  function S:tap17(x, y)
    local u = self.ui
    local _, ui = wins(self)
    local pad = M.padUp()
    local h = u.hit17
    if not (h and h.stage == u.stage and h.sel == (u.sel or 0) and ui and (ui.s or 0) > 0) then h = nil end
    if (u.stage == "main" or u.stage == "items") and u.kind == "pc" then -- the PC's wheel / buttons: no row boxes
      if pad then return true end
      return self:keypressed("return")
    end
    if not h then return true end
    local gx, gy = (x - ui.ox) / ui.s, (y - ui.oy) / ui.s
    local function on(r) return r and gx >= r.x and gy >= r.y and gx < r.x + r.w and gy < r.y + r.h end
    if u.stage == "qty" or u.stage == "sellqty" or u.stage == "boxqty" then
      if pad then return true end
      return self:keypressed(on(h.qty) and "return" or "escape")
    end
    for _, r in ipairs(h) do
      if on(r) then
        if u.stage == "menu" then u.msel = r.i; return self:keypressed("return") end
        if u.sel == r.i then return self:keypressed("return") end
        u.sel, u.note = r.i, nil
        sound(self, "move")
        return true
      end
    end
    if pad or on(h.panel) then return true end
    return self:keypressed("escape")
  end

  function S:touchpressed(L, x, y)
    local u = self.ui
    if u and u.stage and wins(self) then
      -- coordfix marttap (user, phone: every tap bought an ANTIDOTE): a tap used to be A wherever it landed
      if M.TAP_ROWS then return self:tap17(x, y) end
      return self:keypressed("return")
    end
    return oTouch(self, L, x, y)
  end

  -- ---- drawing ----------------------------------------------------------------------------------
  local P = require("src.colosseum.field.FieldPdaScreen")
  local K = require("src.colosseum.field.FieldSkin")

  local function put(ui, e, s, opts)
    if not (e and s) then return end
    opts = opts or {}
    local th = ui:lineHeight(opts.font or 1)
    ui:text(opts.font or 1, s, e.x + (opts.dx or 0), e.y + (e.h - th) / 2, { color = opts.color or M.WHITE, shadow = M.SHADOW,
      align = opts.align, w = opts.align and e.w or nil })
  end
  local function el(W, i) return W.doc.elements[i] end

  -- the list panel rows (from the bar's y, 31 apart), the bar on the chosen one
  local function listRows(self, W, ui, id, o, barEls, rows, sel, panel)
    local first = math.max(1, sel - M.ROWS + 1)
    local barY
    for _, i in ipairs(barEls) do
      local e = el(W, i)
      if e then
        local ob = o.els[i] or GameWindows.newObj(e.x, e.y)
        barY = barY or e.y
        ob.y = e.y + (sel - first) * M.ROW_H
        o.els[i] = ob
      end
    end
    W:drawWindow(ui, id, o)
    local th = ui:lineHeight(1)
    local y0 = barY or 149
    local hit = { stage = self.ui.stage, sel = self.ui.sel or 0, panel = panel } -- coordfix marttap
    self.ui.hit17 = hit
    for k = first, math.min(#rows, first + M.ROWS - 1) do
      local r = rows[k]
      local y = y0 + (k - first) * M.ROW_H
      hit[#hit + 1] = { i = k, x = panel.x, y = y, w = panel.w, h = M.ROW_H } -- coordfix marttap
      ui:text(1, r.name, panel.x + 12, y + (30 - th) / 2, { color = r.grey and M.GREY or M.WHITE })
      if r.right and M.PRICE_SIGN_DX and r.right:sub(1, 1) == "$" then -- uifx1 r7: Dolphin c9 "P   300": the sign in a column, the number right-aligned
        local rx, nw, sw = panel.x + panel.w - 16, ui:textWidth(1, r.right:sub(2)), ui:textWidth(1, "$")
        ui:text(1, "$", math.min(rx - M.PRICE_SIGN_DX, rx - nw - sw - 4), y + (30 - th) / 2, { color = M.WHITE }) -- (a wide price pushes the sign left)
        ui:text(1, r.right:sub(2), panel.x, y + (30 - th) / 2, { color = M.WHITE, align = "right", w = panel.w - 16 })
      elseif r.right then ui:text(1, r.right, panel.x, y + (30 - th) / 2, { color = M.WHITE, align = "right", w = panel.w - 16 }) end
    end
  end

  local function descBox(self, ui, e, s)
    if not (e and s) then return end
    local th = ui:lineHeight(1)
    for i, ln in ipairs(ui:wrap(1, s, e.w)) do
      if i > 3 then break end
      ui:text(1, ln, e.x, e.y + (i - 1) * (th + 2), { color = M.WHITE })
    end
  end

  local function qtyWindow(self, W, ui, id, qty, total)
    local o = P.windowOpts(W, ui, id, {})
    W:drawWindow(ui, id, o)
    if self.ui.hit17 and W.bounds then -- coordfix marttap
      local okB, bx, by, bw, bh = pcall(W.bounds, W, id)
      if okB and type(bx) == "table" then bx, by, bw, bh = bx.x, bx.y, bx.w, bx.h end
      if okB and bx and bh then self.ui.hit17.qty = { x = bx, y = by, w = bw, h = bh } end
    end
    local digits = {}
    for _, x in ipairs(W:elements(id)) do
      local e = x.e
      if e.s == 0 and e.w == 13 and e.h == 22 then digits[#digits + 1] = e end
      if e.s == 0 and e.w == 132 and e.h == 19 and total then put(ui, e, total, { align = "right" }) end
    end
    table.sort(digits, function(a, b) return a.x > b.x end) -- ones first
    local q = qty
    for _, e in ipairs(digits) do
      ui:text(1, tostring(q % 10), e.x, e.y + (e.h - ui:lineHeight(1)) / 2, { color = M.WHITE, align = "center", w = e.w })
      q = math.floor(q / 10)
    end
  end

  local function drawMart(self, L, W, ui, u)
    local b = bag(self)
    if u.stage == "menu" then
      do -- coordfix marttap: the three rows' boxes (both looks draw them at the window's rows)
        local win = W:window(M.MART_MENU)
        local fr = M.MENU_FRAME7 and win or { x = 0, y = 0 }
        local hit = { stage = "menu", sel = u.sel or 0 }
        for k, c in ipairs(W:choices(M.MART_MENU)) do
          hit[k] = { i = k, x = (fr.x or 0) + c.e.x - 24, y = (fr.y or 0) + c.e.y - 3, w = 150, h = 30 }
        end
        u.hit17 = hit
      end
      local okU, U1 = pcall(require, "src.colosseum.field.UiFx1Msg") -- uifx1 r7: Dolphin c9's framed menu + ball cursor
      if M.MENU_FRAME7 and okU and U1.drawMartMenu(self.f, W, ui, u.msel, { text(self, M.TEXT.BUY, "BUY"), text(self, M.TEXT.SELL, "SELL"), text(self, M.TEXT.QUIT, "QUIT") }) then
        -- uifx1 r7: Dolphin c9 - the clerk's line stays in the framed message window under the menu: the welcome
        -- (15009) first, "May I help you with anything else?" (15006) after a BUY / SELL
        local b7 = bag(self)
        local raw = b7 and b7:pocketText(u.left7 and M.MSG_AGAIN7 or M.MSG_HELLO7, nil)
        if not u.coupon9 and type(raw) == "string" then -- the line breaks (code 0x00) kept, the other codes dropped
          pcall(U1.drawMartMsg, self.f, W, ui, (raw:gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")))
        end
        return
      end
      -- 0x62: three text rows at 100,60 + 30k (no frame of its own: a dark box stands in)
      K.put(ui, "BOX", 78, 50, 150, 104, 14)
      local rows = W:choices(M.MART_MENU)
      for k, c in ipairs(rows) do
        local e = c.e
        local s = text(self, e.m, ({ "BUY", "SELL", "QUIT" })[k])
        ui:text(1, s, e.x, e.y + 2, { color = k == u.msel and M.GOLD or M.WHITE, shadow = M.SHADOW })
        if k == u.msel then K.hand(ui, e.x - 8, e.y + 2 + ui:lineHeight(1) / 2, 0.42) end
      end
      return
    end
    if u.stage == "buy" or u.stage == "qty" then
      u.left7 = true -- uifx1 r7
      local o = P.windowOpts(W, ui, M.MART_LIST, {})
      o.skip[1329] = true -- the full-screen element (a run-time fill: the field stays visible)
      for i = 681, 684 do o.skip[i] = true end -- the coupon ranks (the coupon exchange's)
      pcall(require("src.colosseum.front.Coupon9").listOpts, self, W, ui, u, o) -- front r9: a coupon mart shows its rank picture (0x8002AB40)
      local rows = {}
      for _, id in ipairs(u.list) do rows[#rows + 1] = { name = self:itemName(id), right = require("src.colosseum.front.Coupon9").unit(self, self:price(id)) or money(self:price(id)) } end -- front r9: coupon prices
      rows[#rows + 1] = { name = text(self, 11006, "CANCEL") }
      listRows(self, W, ui, M.MART_LIST, o, { 642, 643, 644, 645, 655 }, rows, u.sel, el(W, 646))
      put(ui, el(W, 658), require("src.colosseum.front.Coupon9").count(self) or money(self.st.money), { align = "right" }) -- front r9: the coupons on a coupon mart (0x8002ACB8)
      local id = u.list[u.sel]
      put(ui, el(W, 680), text(self, M.TEXT.HELD, "Quantity held"))
      if id then
        if M.HELD_NAME then put(ui, el(W, 679), ("%s x %d"):format(self:itemName(id), self.st.bag[id] or 0)) -- uifx1: Dolphin "POTION x 8" (the name and the count, left)
        else put(ui, el(W, 679), tostring(self.st.bag[id] or 0), { align = "right" }) end
      end
      local it = id and b and b:item(id)
      descBox(self, ui, el(W, 668), u.note or (it and clean(b:pocketText(it.d, ""))) or text(self, M.TEXT.QUIT_SHOP, ""))
      if u.stage == "qty" then qtyWindow(self, W, ui, M.MART_QTY, u.qty, require("src.colosseum.front.Coupon9").unit(self, self:price(id) * u.qty) or money(self:price(id) * u.qty)) end -- front r9
      return
    end
    if u.stage == "sell" or u.stage == "sellqty" then
      u.left7 = true -- uifx1 r7
      -- the bag's window in mode 3: its money box shows
      local list = b and b:tabItems(u.tab) or {}
      local o = P.windowOpts(W, ui, M.BAG, {})
      local BW = require("src.colosseum.field.FieldBagWindows")
      if BW.tabs17 then BW.tabs17(b, W, o, { tab = u.tab }) end
      for _, i in ipairs({ 533, 534, 535 }) do o.skip[i] = nil end
      local rows = {}
      for _, id in ipairs(list) do rows[#rows + 1] = { name = self:itemName(id), right = "x" .. tostring(self.st.bag[id] or 0) } end
      rows[#rows + 1] = { name = text(self, 11006, "CANCEL") }
      listRows(self, W, ui, M.BAG, o, { 506, 507, 508, 509, 531 }, rows, u.sel, el(W, 510))
      if BW.title17 then BW.title17(b, W, ui, { tab = u.tab }) end
      put(ui, el(W, 535), money(self.st.money), { align = "right" })
      local id = list[u.sel]
      local it = id and b:item(id)
      descBox(self, ui, el(W, 543), u.note or (it and clean(b:pocketText(it.d, ""))) or text(self, 11031, ""))
      if u.stage == "sellqty" then qtyWindow(self, W, ui, M.MART_QTY, u.qty, money(math.floor(self:price(u.sellId) / 2) * u.qty)) end
    end
  end

  -- the PC scene's model (pcbox_menu's savor) into a canvas
  local function pcModel(self, ui, u, x, y, w, h)
    local f = self.f
    if u.model == nil then
      u.model = false
      for _, rec in ipairs(f.index and f.index.models or {}) do
        if rec.archive == "pcbox_menu" and rec.name == "savor" then
          local okm, m = pcall(require("src.colosseum.field.FieldActor").model, f, rec)
          if okm and m and m.mesh then u.model = m; u.clip = require("src.colosseum.field.FieldActor").clip(m, 1); u.rec = rec end
        end
      end
    end
    local m = u.model
    if not m then return end
    local g = love.graphics
    local s = math.min(2, ui.s or 1)
    local cw, ch = math.max(32, math.floor(w * s)), math.max(32, math.floor(h * s))
    if not u.canvas or u.canvas:getWidth() ~= cw or u.canvas:getHeight() ~= ch then
      u.canvas = g.newCanvas(cw, ch, { dpiscale = 1, msaa = 0 })
    end
    local t0 = love.timer.getTime()
    local frame = ((t0 - (u.t0 or t0)) * 60) % math.max(1, u.clip and u.clip.frames or 1)
    if m.mesh.skin then m.mesh:setPose(u.clip, frame) end
    local MM = require("src.colosseum.render.ModelMesh")
    local r = u.rec
    local cy = (r.bmin[2] + r.bmax[2]) / 2
    local size = math.max(r.bmax[1] - r.bmin[1], r.bmax[2] - r.bmin[2])
    local d = size * 1.6
    local view = MM.lookAt(0, cy + size * 0.1, d, 0, cy, 0)
    local vp = MM.mul4(MM.perspective(math.rad(35), cw / ch, d * 0.05, d * 10), view)
    g.push("all"); g.origin(); g.setScissor()
    g.setCanvas({ u.canvas, depth = true })
    g.clear(0, 0, 0, 0, true, 1)
    g.setColor(1, 1, 1, 1)
    m.mesh:draw(vp, { flipY = -1, texMatrix = true, view = view, lights = r.lights })
    g.setCanvas(); g.pop()
    M.stats.pcModelMs = (love.timer.getTime() - t0) * 1000
    g.setColor(1, 1, 1, 1)
    g.draw(u.canvas, x, y, 0, w / cw, h / ch)
  end

  local function gradient(L)
    local g = love.graphics
    g.push("all"); g.origin(); g.setScissor()
    local v = L.view
    local n = 32
    for k = 0, n - 1 do
      local t = k / (n - 1)
      g.setColor(M.GRAD_TOP[1] + (M.GRAD_BOTTOM[1] - M.GRAD_TOP[1]) * t, M.GRAD_TOP[2] + (M.GRAD_BOTTOM[2] - M.GRAD_TOP[2]) * t,
        M.GRAD_TOP[3] + (M.GRAD_BOTTOM[3] - M.GRAD_TOP[3]) * t, 1)
      g.rectangle("fill", v.x, v.y + v.h * k / n, v.w, v.h / n + 1)
    end
    g.pop()
  end

  local function buttons(self, W, ui, id, labels, sel)
    local o = P.windowOpts(W, ui, id, {})
    -- the chosen button's highlight piece (the second 247 x 35 sprite) sits on the chosen row
    local frames, hi = {}, nil
    for _, x in ipairs(W:elements(id)) do
      local e = x.e
      if e.w == 247 and e.h == 35 and e.s > 0 then
        if e.s == 177 then hi = x else frames[#frames + 1] = x end
      end
      if e.w == 247 and e.h == 35 and e.s == 0 then o.skip[x.i] = true end
    end
    table.sort(frames, function(a, b) return a.e.y < b.e.y end)
    if hi and frames[sel] then
      local ob = GameWindows.newObj(frames[sel].e.x, frames[sel].e.y)
      o.els[hi.i] = ob
    end
    W:drawWindow(ui, id, o)
    local rows = W:choices(id)
    for k, c in ipairs(rows) do
      if id == M.PC_MAIN and M.PC_DIM7 then put(ui, c.e, text(self, c.e.m, labels[k]), { color = k == sel and M.WHITE or M.PC_DIM7 }) else -- uifx1 r7: Dolphin m7pc - the chosen row white, the others dim blue
      put(ui, c.e, text(self, c.e.m, labels[k]), { color = k == sel and M.GOLD or M.WHITE }) end
    end
  end

  local function drawPC(self, L, W, ui, u)
    gradient(L)
    for _, id in ipairs(M.PC_DISCS) do W:drawWindow(ui, id, P.windowOpts(W, ui, id, {})) end
    local wheel7 = M.PC_WHEEL7 and u.stage == "main" and not u.save58draw -- uifx1 r7: Dolphin m7pc - the four icons (0x20-0x23) on a wheel, not a PC model
    if not u.save58draw and not wheel7 then pcModel(self, ui, u, 360, 96, 280, 330) end -- uifx1: Dolphin's save page shows no PC (its title is "Save")
    W:drawWindow(ui, M.PC_TOP, P.windowOpts(W, ui, M.PC_TOP, {}))
    W:drawWindow(ui, M.PC_BOTTOM, P.windowOpts(W, ui, M.PC_BOTTOM, {}))
    if wheel7 then -- uifx1 r7: over the bars (Dolphin: the Exit icon covers the bottom bar)
      local okW, r = pcall(require("src.colosseum.field.UiFx1Msg").drawPcWheel, self.f, W, ui, u)
      if not (okW and r) then pcModel(self, ui, u, 360, 96, 280, 330) end
    end
    -- the title (0x1A's text box) and the help line (0x19's); in the item box (0x25) the
    -- help line is closed (0x8003A520 closes 0x19 / 0x1B) and the box's own title takes the bar
    local inBox = u.stage == "box" or u.stage == "boxqty"
    if not inBox then
      for _, x in ipairs(W:elements(M.PC_TOP)) do if x.e.s == 0 and x.e.w > 100 then put(ui, x.e, u.save58draw and text(self, M.TEXT.PC_MAIN[3], "Save") or text(self, M.TEXT.PC, "PC")) end end -- uifx1
      W:drawWindow(ui, M.PC_HELP, P.windowOpts(W, ui, M.PC_HELP, {}))
      local help = u.note or text(self, u.stage == "main" and M.TEXT.PC_ASK or M.TEXT.PC_WHAT, "")
      for _, x in ipairs(W:elements(M.PC_HELP)) do if x.e.s == 0 and x.e.w > 100 then put(ui, x.e, help) end end
    end
    if u.stage == "main" and u.save58draw then -- uifx1: the save page (Dolphin): no PC buttons under the summary
    elseif u.stage == "main" then
      buttons(self, W, ui, M.PC_MAIN, { "POKeMON Storage", "Item Storage", "Save", "Exit" }, u.msel)
    elseif u.stage == "items" then
      buttons(self, W, ui, M.PC_ITEMS, { "Withdraw Items", "Deposit Items", "Toss Items", "Exit" }, u.msel)
    else
      -- the item box (0x25): the PC's items, or the bag's for a deposit
      local b = bag(self)
      local list = u.mode == "deposit" and (b and b:tabItems(u.tab) or {}) or self:pcList()
      local rows = {}
      for _, id in ipairs(list) do
        local n = u.mode == "deposit" and (self.st.bag[id] or 0) or (self:pcItems()[id] or 0)
        rows[#rows + 1] = { name = self:itemName(id), right = "x" .. n }
      end
      rows[#rows + 1] = { name = text(self, M.TEXT.PC_CANCEL, "Cancel") }
      local o = P.windowOpts(W, ui, M.PC_BOX, {})
      listRows(self, W, ui, M.PC_BOX, o, { 899, 900, 901, 902 }, rows, u.sel, el(W, 906))
      put(ui, el(W, 909), text(self, ({ withdraw = 7010, deposit = 7011, toss = 7012 })[u.mode] or 7004, ""))
      put(ui, el(W, 908), u.mode == "deposit" and text(self, require("src.colosseum.field.FieldBag").TEXT.POCKETS[u.tab], "")
        or text(self, 7004, "Item Storage"))
      local id = list[u.sel]
      local it = id and b and b:item(id)
      descBox(self, ui, el(W, 907), u.note or (it and clean(b:pocketText(it.d, ""))) or text(self, M.TEXT.PC_BACK, ""))
      if u.stage == "boxqty" then qtyWindow(self, W, ui, M.MART_QTY, u.qty, nil) end
    end
  end

  function S:draw(L)
    local u = self.ui
    local W, ui = wins(self)
    if u and u.stage and W then
      ui:begin(L)
      if u.kind == "mart" then drawMart(self, L, W, ui, u) elseif u.kind == "pc" then drawPC(self, L, W, ui, u) end
      ui:finish()
      return
    end
    return oDraw(self, L)
  end
end

return M
