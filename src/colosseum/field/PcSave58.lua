-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 58: THE PC'S SAVE ASKS FIRST (start.dol 0x80038A0C, called from the PC menu 0x8003842C; FRONT r11 found
-- it). The port's PC SAVE (field/FieldShop17) saved at once.
--
-- The game's save scene, a small state machine:
--   state 0: window 0x28 (the save summary: name / play time / snagged / purified - the top menu's CONTINUE
--            window 0x16's rows) opens; the help line's message becomes 0x3C01 ("save your progress?"); -> 1
--   state 1: the summary's values (message codes 0x4C play time, 0x2F / 0x30 the two counts), then the YES / NO
--            helper 0x8001E074 (kind 0 = window 0x11 at 0x3C, 0x118, first row 0 = YES): YES -> 2, NO / B -> leave
--   state 2: the save area is copied aside, the card's file read (0x801D0748 (3, 2, 0)); when the card holds a
--            saved game (its state word 4 set) with another player id (block 2 +0x2C, 0x8012A5B0 (.., 2, 0))
--            and THIS game has never been saved (its word 4 clear): 0x1B60 ("Overwrite current save file?") on
--            the same helper with first row 1 = NO: YES -> save, NO / B -> back to state 0 (the first question);
--            the save area is put back either way
--   state 4: the save (0x801D0748 (4, 2, 0)); -> leave. The caller goes back to the PC menu.
-- The port's card file is colosseum_card.lua (field/FieldCard: the player's id) beside the field save; "this game
-- has a save" = the field state was loaded from a save or saved since (FieldShop .loaded / .saves). NEW GAME moves
-- the old run's files aside (front/FrontEnd.newGameFiles), so 0x1B60 only comes up when another run's files were
-- put back by hand.
-- The question is the PC's help line (window 0x19 shows the message id at r13 - 0x63A0: the scene stores 0x3C01 /
-- 0x1B60 there and puts 0x1B5A, the PC's "Which would you like to access?", back when it ends).
-- RECONSTRUCTED: the save's own card messages (0x801D0748) are not shown - the port keeps its one-line "saved"
-- note in the PC's help line; window 0x28's open / close animation is not played (drawn at rest).
--
-- No game data here.

local M = { ENABLED = true }
M.MSG = { ASK = 0x3C01, OVERWRITE = 0x1B60, SAVED = 15366 } -- uifx1: SAVED = common 15366 "Your progress has been saved!"
M.DONE_MSG = true -- uifx1
M.WIN = { SUMMARY = 0x28, YESNO = 0x11, PC_MAIN = 0x1D }
M.AT = { 0x3C, 0x118 }             -- the YES / NO's spot (0x80038AE8 / 0x80038AEC)
M.FIRST = { ask = 1, overwrite = 2 } -- 0x8001E074's 4th argument: 0 -> YES first, 1 -> NO first
M.LABEL_COLOUR = { 248 / 255, 168 / 255, 0, 1 } -- uifx1
M.SAVE_PAGE = true -- uifx1
M.HIDE_PURIFIED7 = true -- uifx1 r7: the save summary's PURIFIED row hidden at 0 (as the CONTINUE summary)
M.WES7 = true -- uifx1 r7: the save page's Wes model (UiFx1Msg.drawSaveWes)
M.SAVE_ROW = 3                      -- the PC menu's SAVE row (FieldShop17 "Save")
M.stats = { asked = 0, overwriteAsked = 0, saved = 0, declined = 0 }

local A = { ["return"] = true, space = true, z = true, kpenter = true }
local B = { escape = true, backspace = true, x = true }

local function clean(s) return ((s or ""):gsub("\1%z", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")) end

local function windows(shop)
  local okW, W = pcall(function() return require("src.colosseum.field.GameWindows").get(shop.f) end)
  local okU, ui = pcall(function() return require("src.colosseum.field.GameUi").get(shop.f) end)
  if okW and okU and W and ui and W:window(M.WIN.PC_MAIN) then return W, ui end
  return nil
end

local function sound(shop, what)
  local W = windows(shop)
  if W then pcall(require("src.colosseum.field.FieldPartyActions").sound, { f = shop.f }, W, M.WIN.PC_MAIN, what) end
end

-- a message's text (system_tool first, then common)
function M.text(shop, id)
  local f = shop and shop.f
  local cache = f and f.cache
  if cache then
    for _, path in ipairs({ "data/generated/colosseum_text/system_tool.lua", "data/generated/colosseum_text/common.lua" }) do
      f.text58 = f.text58 or {}
      if f.text58[path] == nil then
        local ok, t = pcall(cache.loadLua, cache, path)
        f.text58[path] = ok and type(t) == "table" and t or false
      end
      local t = f.text58[path]
      if t and type(t[id]) == "string" then return clean(t[id]) end
    end
  end
  return ""
end

-- the player id written in a card file's source (nil when there is none)
function M.cardId(src)
  if type(src) ~= "string" then return nil end
  local chunk = loadstring(src)
  if not chunk then return nil end
  setfenv(chunk, {})
  local ok, doc = pcall(chunk)
  return ok and type(doc) == "table" and type(doc.tid) == "number" and doc.tid or nil
end

-- state 2's test: the card's save belongs to another game and this game was never saved
-- io: { hasSave = bool, cardId = n|nil } (the card side), cur: { id = n, saved = bool }
function M.otherGame(io, cur)
  if not (io and io.hasSave) then return false end
  if cur and cur.saved then return false end
  if io.cardId == nil or not cur or cur.id == nil then return false end
  return io.cardId ~= cur.id
end

local function cardSide()
  local fs = love and love.filesystem
  if not fs then return { hasSave = false } end
  local has = fs.getInfo and fs.getInfo("colosseum_field_state.lua") ~= nil
  local ok, src = pcall(fs.read, "colosseum_card.lua")
  return { hasSave = has, cardId = ok and M.cardId(src) or nil }
end

local function current(shop)
  local okC, card = pcall(function() return require("src.colosseum.field.FieldCard").get(shop.f) end)
  return { id = okC and card and card.tid or nil, saved = (shop.loaded and true or false) or (shop.saves or 0) > 0 }
end

-- the summary's four values for the running game
function M.summary(shop)
  local f = shop.f
  local out = { name = "WES", seconds = 0, snagged = 0, purified = 0 }
  pcall(function() local c = require("src.colosseum.field.FieldCard").get(f); out.seconds = c and c.seconds or 0 end)
  pcall(function() local N = require("src.colosseum.field.FieldNames").get(f); if N and N.player then out.name = N.player end end)
  pcall(function()
    local flags = shop.s and shop.s.flags
    local okS, sh = pcall(f.cache.loadLua, f.cache, require("src.colosseum.Shadow22Import").PATH)
    if flags and okS and type(sh) == "table" then
      for _, r in ipairs(sh.flags or {}) do if r.snag and flags:test(r.snag) then out.snagged = out.snagged + 1 end end
    end
  end)
  local function count(list) for _, m in pairs(list or {}) do if type(m) == "table" and m.purified then out.purified = out.purified + 1 end end end
  count(shop.st and shop.st.party)
  pcall(function() for _, box in pairs(require("src.colosseum.field.Pc33").boxes(shop.st)) do count(box) end end)
  return out
end

-- the flow (pure: no drawing); returns "saved" / "closed" / nil
function M.answer(shop, u, yes, io)
  if u.q58 == "ask" then
    if not yes then u.stage, u.q58 = "main", nil; M.stats.declined = M.stats.declined + 1; return "closed" end
    if M.otherGame(io or cardSide(), current(shop)) then
      u.q58, u.sel58 = "overwrite", M.FIRST.overwrite
      M.stats.overwriteAsked = M.stats.overwriteAsked + 1
      return nil
    end
  elseif u.q58 == "overwrite" then
    if not yes then u.q58, u.sel58 = "ask", M.FIRST.ask; return nil end -- back to state 0
  end
  shop:save()
  M.stats.saved = M.stats.saved + 1
  u.stage, u.q58 = "main", nil
  u.note = "The game was saved."
  return "saved"
end

function M.start(shop, u)
  u.stage, u.q58, u.sel58, u.note = "save58", "ask", M.FIRST.ask, nil
  u.sum58 = M.summary(shop)
  M.stats.asked = M.stats.asked + 1
end

function M.key(shop, u, key)
  if u.q58 == "done" then -- uifx1: the saved line waits for A / B, then the PC menu
    if A[key] or B[key] then sound(shop, "decide"); u.stage, u.q58, u.note = "main", nil, nil end
    return true
  end
  if key == "up" or key == "w" or key == "down" or key == "s" then
    u.sel58 = u.sel58 == 1 and 2 or 1
    sound(shop, "move")
  elseif A[key] then
    sound(shop, u.sel58 == 1 and "decide" or "cancel")
    if M.answer(shop, u, u.sel58 == 1) == "saved" and M.DONE_MSG then u.stage, u.q58 = "save58", "done" end -- uifx1: Dolphin K08 - "Your progress has been saved!" in the framed message window over the save page
  elseif B[key] then
    sound(shop, "cancel")
    M.answer(shop, u, false)
  end
  return true
end

-- drawn over the PC's main page: window 0x28 (the summary), the question, the YES / NO (window 0x11)
function M.draw(shop, u)
  local W, ui = windows(shop)
  if not W then return end
  local FE = require("src.colosseum.front.FrontEnd")
  local fe = { W = W, ui = ui, gradientBox = FE.gradientBox }
  pcall(function()
    local f = shop.f
    if f.frontDoc58 == nil then f.frontDoc58 = require("src.colosseum.front.Front1Import").load(f.cache) or false end
    fe.doc = f.frontDoc58 or nil
    if fe.doc and not f.frontFix58 then
      f.frontFix58 = true
      local BF = require("src.colosseum.front.BattleFix1")
      pcall(BF.addSprites, W, fe.doc); pcall(BF.addDolSprites, W, fe.doc); pcall(BF.addDolTex, ui, fe.doc)
    end
  end)
  local sm = u.sum58 or {}
  if M.WES7 then pcall(require("src.colosseum.field.UiFx1Msg").drawSaveWes, shop.f, ui, u) end -- uifx1 r7: Dolphin m7sv - Wes left of the summary, under the YES / NO
  if W:window(M.WIN.SUMMARY) then
    W:drawWindow(ui, M.WIN.SUMMARY, { label = function(el)
      local m = el.e.m
      if (m == 6034 or m == 6038) and M.HIDE_PURIFIED7 and (sm.purified or 0) == 0 then return "", { 1, 1, 1, 0 }, 1, "left" end -- uifx1 r7: Dolphin m7sv - no PURIFIED row while none is purified (FrontEnd.PURIFIED_ROW71's rule)
      if m == 6031 or m == 6032 or m == 6033 or m == 6034 then return (W:label(m, ui, 1) or ""):gsub("^8", ""), M.LABEL_COLOUR or { 1, 1, 1, 1 }, 1, "left" end -- uifx1: orange (Dolphin; the label's colour code 0x38)
      if m == 6035 then return sm.name or "", { 1, 1, 1, 1 }, 1, "left" end
      if m == 6036 then local s = math.floor(sm.seconds or 0); return ("%02d:%02d"):format(math.floor(s / 3600), math.floor(s / 60) % 60), { 1, 1, 1, 1 }, 1, "left" end
      if m == 6037 then return tostring(sm.snagged or 0), { 1, 1, 1, 1 }, 1, "left" end
      if m == 6038 then return tostring(sm.purified or 0), { 1, 1, 1, 1 }, 1, "left" end
    end })
  end
  if u.q58 == "done" then
    local t = M.text(shop, M.MSG.SAVED)
    pcall(FE.drawAsk, fe, { text = t ~= "" and t or "Your progress has been saved!", yesno = false }) -- uifx1: window 0x10 (framed)
  else
  pcall(FE.drawAsk, fe, { text = nil, yesno = true, x = M.AT[1], y = M.AT[2], sel = u.sel58 or 1 })
  end -- uifx1
end

function M.install(S)
  if S._pcSave58 then return end
  S._pcSave58 = true
  local oKey, oDraw, oTouch = S.keypressed, S.draw, S.touchpressed
  function S:keypressed(key)
    local u = self.ui
    if M.ENABLED and u and u.kind == "pc" and windows(self) then
      if u.stage == "save58" then return M.key(self, u, key) end
      if u.stage == "main" and u.msel == M.SAVE_ROW and A[key] then
        sound(self, "decide")
        M.start(self, u)
        return true
      end
    end
    return oKey(self, key)
  end
  function S:touchpressed(L, x, y)
    local u = self.ui
    if M.ENABLED and u and u.kind == "pc" and u.stage == "save58" then
      local F17 = require("src.colosseum.field.FieldShop17") -- coordfix marttap: beside the on-screen buttons a tap is nothing
      if F17.TAP_ROWS and F17.padUp() then return true end
      return M.key(self, u, "return")
    end
    return oTouch and oTouch(self, L, x, y)
  end
  function S:draw(L)
    local u = self.ui
    if M.ENABLED and u and u.kind == "pc" and u.stage == "save58" then
      -- the question is the PC's help-line message (r13 - 0x63A0: 0x3C01 / 0x1B60, back to 0x1B5A after)
      local note = u.note
      u.stage, u.note = "main", M.text(self, u.q58 == "overwrite" and M.MSG.OVERWRITE or M.MSG.ASK)
      u.save58draw = M.SAVE_PAGE -- uifx1: the save page (title "Save", no PC buttons / model)
      local ok, err = pcall(oDraw, self, L)
      u.save58draw = nil
      u.stage, u.note = "save58", note
      local W, ui = windows(self)
      if W then
        ui:begin(L)
        local okD, errD = pcall(M.draw, self, u)
        ui:finish()
        if not okD then M.stats.drawError = tostring(errD) end
      end
      if not ok then M.stats.drawError = tostring(err) end
      return
    end
    return oDraw(self, L)
  end
end

return M
