-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 153: THE PARTY MENU'S MOVE AND MAIL ROWS, AND THE MOVE SCREEN.
--
-- ROWS   GetMonSubmenuItems as the cartridge runs it (field.gen2RomTables.
--        monSubmenu153, src/import/Gen2Parity153.lua): after the field
--        moves, STATS, SWITCH, then MOVE (Gold / Silver / Crystal / Prism --
--        Polished has none), then ITEM -- or MAIL when the mon holds mail
--        (ItemIsMail run over every item, mailItems153) -- then CANCEL, each
--        with MonMenuOptionStrings' label.  An egg gets STATS SWITCH CANCEL.
--
-- MOVE   ManagePokemonMoves / MoveScreenLoop: the screen the cartridge's own
--        SetUpMoveScreenBG + SetUpMoveList + PlaceMoveData drew at import
--        (moveScreen153): the two boxes, the type box, and the bottom rows
--        PlaceMoveData leaves for the highlighted move (type, power, Prism's
--        accuracy, the description), in the layout's CGB colours.  The app
--        prints the mon's nickname, level, moves and PP where the cartridge
--        does (the `ld hl, coord` before each), the party icon where
--        MoveList_InitAnimatedMonIcon puts it, and the arrows when there is
--        another mon left / right (PlaceMoveScreenArrows).
--          UP/DOWN   the cursor (2D menu: x 1, rows from y 3, two apart)
--          A         first press: the hollow cursor stays on that move (under
--                    the cursor while it sits there) and
--                    the bottom box says "Where?"; second press swaps the
--                    two moves with their PP (SFX_SWITCH_POKEMON twice)
--          B         while moving: back to the first move; else leave
--          LEFT/RIGHT the previous / next mon that is not an egg (not while
--                    moving)
--
-- MAIL   MonMailAction: READ / TAKE / QUIT (its MenuData strings).  TAKE asks
--        to send the mail to the PC (save.mailbox153, the mailbox's ten
--        slots); NO asks whether the message may be lost, and YES puts the
--        mail back in the PACK.  READ has no message to show: the port keeps
--        no mail text, so it closes the menu.
-- Nothing in this file holds cartridge data.
local M = {}

local function rom(game)
  local d = game and game.data
  local f = d and d.field
  return f and f.gen2RomTables or nil
end

local function usable(s)
  return type(s) == "string" and s ~= "" and not s:find("[<{]")
end

local function tableOf(T, k)
  if type(T) ~= "table" then return nil end
  local v = T[k]
  if v == nil then v = T[tostring(k)] end
  return v
end

-- ------------------------------------------------------------ mail
function M.isMail(game, itemId)
  local R = rom(game)
  local list = R and R.mailItems153
  if type(list) ~= "table" or not itemId then return false end
  local def = game.data.items and game.data.items[itemId]
  local idx = def and tonumber(def.index)
  if not idx then return false end
  for _, v in pairs(list) do if tonumber(v) == idx then return true end end
  return false
end

-- ------------------------------------------------------------ rows
-- MONMENUVALUE_*: 1 STATS 2 SWITCH 3 ITEM 4 CANCEL 5 MOVE 6 MAIL (pret's order)
local VALUE_ACTION = { [1] = "stats", [2] = "switch", [3] = "item", [4] = "quit" }

function M.rows(game, items, mon, partyMenu)
  local R = rom(game)
  local S = R and R.monSubmenu153
  if not (S and type(S.rows) == "table" and type(items) == "table" and mon) then return end
  local isEgg = require("src.pokemon.Party").isEgg(mon)
  local mail = (not isEgg) and M.isMail(game, mon.item) and tableOf(S.rows, "mail") or nil
  local list = isEgg and tableOf(S.rows, "egg") or mail or tableOf(S.rows, "plain")
  if type(list) ~= "table" then return end
  -- the app's rows by action; everything else (field moves, hooked rows)
  -- stays in front, in order
  local byAction, front = {}, {}
  for _, it in ipairs(items) do
    if it.action and VALUE_ACTION[1] and (it.action == "stats" or it.action == "switch" or it.action == "item" or it.action == "quit") then
      byAction[it.action] = it
    else
      front[#front + 1] = it
    end
  end
  if isEgg then front = {} end
  local tail = {}
  for i = 1, 12 do
    local r = tableOf(list, i)
    if type(r) ~= "table" then break end
    local v = tonumber(r.value)
    local label = usable(r.label) and r.label or nil
    -- the import's role (MONMENUVALUE 1-4 fixed; MAIL = the mail run's own row)
    local role = r.role or (v == 5 and "move") or (v == 6 and "mail") or nil
    local act = VALUE_ACTION[v]
    if role == "stats" or role == "switch" or role == "item" then act = role
    elseif role == "cancel" then act = "quit"
    elseif role then act = nil end
    if act and byAction[act] then
      local it = byAction[act]
      if label then it.label = label end
      tail[#tail + 1] = it
    elseif role == "move" and label and M.available(game) then
      tail[#tail + 1] = { label = label, onSelect = function()
        M.open(game, partyMenu)
      end }
    elseif role == "mail" and label then
      tail[#tail + 1] = { label = label, onSelect = function()
        M.mailMenu(game, mon, partyMenu)
      end }
    end
  end
  if #tail == 0 then return end
  for i = #items, 1, -1 do items[i] = nil end
  for _, it in ipairs(front) do items[#items + 1] = it end
  for _, it in ipairs(tail) do items[#items + 1] = it end
end

-- ------------------------------------------------------------ mail menu
local MAILBOX = 10 -- MAILBOX_CAPACITY (pret's constant)

function M.mailMenu(game, mon, partyMenu)
  local R = rom(game)
  local S = R and R.monSubmenu153
  local labels = S and S.mailMenu or {}
  local Menu = require("src.ui.Menu")
  local TextBox = require("src.render.TextBox")
  local Bag = require("src.inventory.Bag")
  local text = game.data.text or {}
  local name = mon.nickname or (game.data.pokemon[mon.species] or {}).name or "?"
  local function T(key)
    local v = text["MonMailAction." .. key] or text[key] or text["_" .. key]
    if type(v) ~= "string" or v:find("{GEN2_TEXT", 1, true) then return nil end
    return (v:gsub("{RAM:wStringBuffer1}", name):gsub("{RAM:wNameBuffer}", name))
  end
  local function say(s, done)
    if s then game.stack:push(TextBox.new(game, s, done)) elseif done then done() end
  end
  local function close()
    if partyMenu then partyMenu.submenu = nil end
  end
  local function take()
    local ask = T("MailAskSendToPCText")
    local function toBag()
      local lose = T("MailLoseMessageText")
      local function doIt()
        local _, err = Bag.takeHeld(game.save, mon, game.data)
        if err == "full" then say(T("MailNoSpaceText"), close) else say(T("MailDetachedText"), close) end
      end
      if lose then
        game.stack:push(TextBox.new(game, lose, nil, { choice = function(yes) if yes then doIt() else close() end end }))
      else doIt() end
    end
    local function toPC()
      game.save.mailbox153 = game.save.mailbox153 or {}
      local box = game.save.mailbox153
      if #box >= MAILBOX then say(T("MailboxFullText"), close) return end
      box[#box + 1] = { item = mon.item }
      mon.item = nil
      say(T("MailSentToPCText"), close)
    end
    if ask then
      game.stack:push(TextBox.new(game, ask, nil, { choice = function(yes) if yes then toPC() else toBag() end end }))
    else
      toBag()
    end
  end
  local box = labels.box or { 12, 10, 19, 17 }
  game.stack:push(Menu.new(game, {
    { label = labels[1] or "READ", onSelect = function() close() end },
    { label = labels[2] or "TAKE", onSelect = take },
    { label = labels[3] or "QUIT", onSelect = function() close() end },
  }, { tx = box[1], ty = box[2], tw = box[3] - box[1] + 1, th = box[4] - box[2] + 1 }))
end

-- ------------------------------------------------------------ the screen
function M.tables(game)
  local R = rom(game)
  local T = R and R.moveScreen153
  if type(T) ~= "table" or T.error or type(T.tm) ~= "string" or type(T.pool) ~= "table"
     or type(T.pals) ~= "table" or type(T.moves) ~= "table" then return nil end
  return T
end

function M.available(game)
  return M.tables(game) ~= nil
end

local Screen = {}
Screen.__index = Screen
Screen.isOpaque = true

local function pixelsOf(h)
  if type(h) ~= "string" or #h < 32 then return nil end
  local px = {}
  for y = 0, 7 do
    local lo = tonumber(h:sub(y * 4 + 1, y * 4 + 2), 16) or 0
    local hi = tonumber(h:sub(y * 4 + 3, y * 4 + 4), 16) or 0
    for x = 0, 7 do
      local b = 7 - x
      px[y * 8 + x + 1] = math.floor(lo / 2 ^ b) % 2 + (math.floor(hi / 2 ^ b) % 2) * 2
    end
  end
  return px
end

local function codesOf(h)
  local out = {}
  for i = 1, #h / 2 do out[i] = tonumber(h:sub(i * 2 - 1, i * 2), 16) or 0x7F end
  return out
end

local function palette(T, n)
  local out = {}
  for c = 1, 4 do
    local col = tableOf(T.pals, n * 4 + c)
    if type(col) ~= "table" then return nil end
    out[c] = { tableOf(col, 1) or 0, tableOf(col, 2) or 0, tableOf(col, 3) or 0 }
  end
  return out
end

local function tileHex(T, t, a)
  local key = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
  local idx = tableOf(T.tiles, key)
  return idx and tableOf(T.pool, idx) or nil
end

local function paintCell(img, T, x, y, t, a)
  local pal = palette(T, a % 8) or { { 255, 255, 255 }, { 170, 170, 170 }, { 85, 85, 85 }, { 0, 0, 0 } }
  local px = pixelsOf(tileHex(T, t, a))
  local xf, yf = math.floor(a / 32) % 2 == 1, math.floor(a / 64) % 2 == 1
  for yy = 0, 7 do
    for xx = 0, 7 do
      local sx, sy = xf and 7 - xx or xx, yf and 7 - yy or yy
      local col = pal[(px and px[sy * 8 + sx + 1] or 0) + 1]
      img:setPixel(x * 8 + xx, y * 8 + yy, col[1] / 255, col[2] / 255, col[3] / 255, 1)
    end
  end
end

local images = setmetatable({}, { __mode = "k" })
-- the screen with the bottom rows of `which` (a move index, or "where")
local function bake(T, which, extra)
  images[T] = images[T] or {}
  local key = tostring(which) .. "|" .. (extra or "")
  local cache = images[T]
  if cache[key] ~= nil then return cache[key] or nil end
  cache.n = (cache.n or 0) + 1
  if cache.n > 48 then images[T] = { n = 1 } cache = images[T] end
  if not (love.image and love.image.newImageData) then return nil end
  local tm, at = codesOf(T.tm), codesOf(T.at)
  local rowsHex = which == "where" and T.where or tableOf(T.moves, which)
  local from = tonumber(T.rowFrom) or 10
  if type(rowsHex) == "string" then
    local rows = codesOf(rowsHex)
    for i, t in ipairs(rows) do tm[from * 20 + i] = t end
  end
  if extra then
    for cell, code in extra:gmatch("(%d+)=(%d+)") do tm[tonumber(cell) + 1] = tonumber(code) end
  end
  local img = love.image.newImageData(160, 144)
  for i = 0, 359 do paintCell(img, T, i % 20, math.floor(i / 20), tm[i + 1] or 0x7F, at[i + 1] or 0) end
  local out = love.graphics.newImage(img)
  out:setFilter("nearest", "nearest")
  cache[key] = out
  return out
end

local function party(game, pm)
  return (pm and pm.party) or game.save.party
end

function M.open(game, partyMenu)
  local T = M.tables(game)
  if not T then return false end
  local mons = party(game, partyMenu)
  local index = partyMenu and partyMenu.index or 1
  local mon = mons[index]
  if not mon or require("src.pokemon.Party").isEgg(mon) then return false end
  local self = setmetatable({ game = game, T = T, mons = mons, index = index, cursor = 1, counter = 0,
    partyMenu = partyMenu }, Screen)
  if partyMenu then partyMenu.submenu = nil end
  game.stack:push(self)
  return self
end

function Screen:mon() return self.mons[self.index] end

function Screen:moveCount()
  local n = 0
  for _, mv in ipairs(self:mon().moves or {}) do if mv and mv.id then n = n + 1 end end
  return n
end

local function sound(game, name)
  if game.data then pcall(require("src.core.Sound").play, game.data, name) end
end

-- MoveScreenLoop.cycle_right / cycle_left: the next mon that is not an egg
function Screen:cycle(dir)
  local Party = require("src.pokemon.Party")
  local i = self.index + dir
  while self.mons[i] do
    if not Party.isEgg(self.mons[i]) then
      self.index, self.cursor, self.moving = i, 1, nil
      if self.partyMenu then self.partyMenu.index = i end
      return true
    end
    i = i + dir
  end
  return false
end

function Screen:update(dt)
  self.counter = (self.counter + 1) % 320
  local input = self.game.input
  local n = math.max(1, self:moveCount())
  if self.cursor > n then self.cursor = n end
  -- the 2D menu wraps only with w2DMenuFlags1 bit 5 (MoveScreen2DMenuData's)
  local f1 = tableOf(self.T.menu, 5) or 0
  local wrap = math.floor(f1 / 32) % 2 == 1
  if input:wasPressed("up") then
    if self.cursor > 1 then self.cursor = self.cursor - 1 elseif wrap then self.cursor = n end
  elseif input:wasPressed("down") then
    if self.cursor < n then self.cursor = self.cursor + 1 elseif wrap then self.cursor = 1 end
  elseif input:wasPressed("b") then
    sound(self.game, "Press_AB")
    if self.moving then
      self.cursor, self.moving = self.moving, nil
    else
      self.game.stack:pop()
    end
  elseif input:wasPressed("a") then
    sound(self.game, "Press_AB")
    if not self.moving then
      self.moving = self.cursor
    else
      local mv = self:mon().moves
      local a, b = self.moving, self.cursor
      if a ~= b then mv[a], mv[b] = mv[b], mv[a] end
      self.moving = nil
      sound(self.game, "Swap")
    end
  elseif input:wasPressed("right") and not self.moving then
    self:cycle(1)
  elseif input:wasPressed("left") and not self.moving then
    self:cycle(-1)
  end
end

function Screen:sgbPalettes(game)
  local P = require("src.render.PaletteFX")
  return { P.zone(false, 0, 0, 19, 17) }
end

local function cellXY(cell) return (cell % 20) * 8, math.floor(cell / 20) * 8 end

function Screen:draw()
  local T, game = self.T, self.game
  local mon = self:mon()
  local Font = require("src.render.Font")
  local moves = game.data.moves or {}
  local mv = mon.moves or {}
  local cur = mv[self.cursor]
  local which = self.moving and "where" or (cur and moves[cur.id] and tonumber(moves[cur.id].index)) or 1
  -- the glyphs the app places as tiles: arrows, PP heads, <LV>
  local extra = {}
  local Party = require("src.pokemon.Party")
  local A = T.arrows
  if type(A) == "table" then
    local left, right = false, false
    for i = self.index - 1, 1, -1 do if self.mons[i] and not Party.isEgg(self.mons[i]) then left = true break end end
    for i = self.index + 1, #self.mons do if not Party.isEgg(self.mons[i]) then right = true break end end
    if left and A.left then extra[#extra + 1] = A.left.cell .. "=" .. A.left.code end
    if right and A.right then extra[#extra + 1] = A.right.cell .. "=" .. A.right.code end
  end
  local spacing = tonumber(T.spacing) or 40
  local n = self:moveCount()
  local head = T.ppHead
  if type(head) == "table" and T.pp then
    for k = 0, 3 do
      local c = T.pp + k * spacing
      if k < n then
        for j = 1, 4 do local h = tableOf(head, j) if h then extra[#extra + 1] = (c + j - 1) .. "=" .. h end end
      elseif T.ppEmpty then
        extra[#extra + 1] = c .. "=" .. T.ppEmpty
      end
    end
  end
  -- the cursor: ▶ on the row, ▷ (PlaceHollowCursor) on the move being moved
  local menu = T.menu
  local cy, cx = tableOf(menu, 1) or 3, tableOf(menu, 2) or 1
  local step = math.floor((tableOf(menu, 7) or 0x20) / 16)
  if step < 1 then step = 2 end
  -- (Place2DMenuCursor keeps the ▷ as the tile under ▶ while the cursor
  -- sits on it, and puts it back when the cursor leaves)
  if self.moving and self.moving ~= self.cursor then
    extra[#extra + 1] = ((cy + (self.moving - 1) * step) * 20 + cx) .. "=" .. (T.hollow or 0xEC)
  end
  extra[#extra + 1] = ((cy + (self.cursor - 1) * step) * 20 + cx) .. "=" .. (T.cursor or 0xED)
  if T.list and T.emptyName then
    for k = n, 3 do extra[#extra + 1] = (T.list + k * spacing) .. "=" .. T.emptyName end
  end
  local name = mon.nickname or (game.data.pokemon[mon.species] or {}).name or "?"
  local lvCell
  if T.name then
    lvCell = T.name + #Font.encode(name)
    -- the name and level overwrite the box's top line: their cells are blank
    -- under the app's letters
    local lvLen = #tostring(mon.level or 1) + (((mon.level or 0) < 100) and 1 or 0)
    for c = T.name, lvCell + lvLen - 1 do extra[#extra + 1] = c .. "=127" end
    if T.lvCode and (mon.level or 0) < 100 then extra[#extra + 1] = lvCell .. "=" .. T.lvCode end
  end
  -- later entries win (the <LV> glyph over the blank under it)
  do
    local map, order = {}, {}
    for _, e in ipairs(extra) do
      local c, v = e:match("^(%d+)=(%d+)$")
      if c then
        if map[c] == nil then order[#order + 1] = c end
        map[c] = v
      end
    end
    table.sort(order, function(a, b) return tonumber(a) < tonumber(b) end)
    extra = {}
    for _, c in ipairs(order) do extra[#extra + 1] = c .. "=" .. map[c] end
  end
  local img = bake(T, which, table.concat(extra, ","))
  love.graphics.setColor(1, 1, 1, 1)
  if img then love.graphics.draw(img, 0, 0) end
  local PF = require("src.render.PaletteFX")
  pcall(PF.markTrueColor, 0, 0, 160, 144)
  -- the icon (MoveList_InitAnimatedMonIcon's depixel, less the OAM and
  -- frame offsets)
  local ic = T.icon
  local ix, iy = 20, 2
  if type(ic) == "table" then ix, iy = (tableOf(ic, 1) or 36) - 16, (tableOf(ic, 2) or 26) - 24 end
  local okP, PM = pcall(require, "src.ui.PartyMenu")
  if okP and PM._drawIcon then pcall(PM._drawIcon, game, mon, ix, iy, true, self.counter) end
  love.graphics.setColor(0, 0, 0, 1)
  if T.name then
    local x, y = cellXY(T.name)
    Font.draw(name, x, y)
    if lvCell then
      local lx, ly = cellXY(lvCell)
      local lv = tostring(mon.level or 1)
      if (mon.level or 0) < 100 then Font.draw(lv, lx + 8, ly) else Font.draw(lv, lx, ly) end
    end
  end
  if T.list then
    for k = 0, 3 do
      local x, y = cellXY(T.list + k * spacing)
      local m = mv[k + 1]
      local def = m and moves[m.id]
      if def then Font.draw(def.name or m.id, x, y) end
    end
  end
  if T.pp then
    local Pokemon = require("src.pokemon.Pokemon")
    local off = tonumber(T.ppNum) or 3
    for k = 0, n - 1 do
      local m = mv[k + 1]
      local def = m and moves[m.id]
      if def then
        local x, y = cellXY(T.pp + k * spacing + off)
        local curPP = tostring(math.max(0, math.floor(tonumber(m.pp) or 0)))
        local maxPP = tostring(Pokemon.maxPP(def, m))
        Font.draw(string.rep(" ", 2 - #curPP) .. curPP .. "/" .. string.rep(" ", 2 - #maxPP) .. maxPP, x, y)
      end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
end

M._Screen = Screen
return M
