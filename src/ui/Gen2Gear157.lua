-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE POKEGEAR'S MAP, PHONE AND RADIO CARDS FROM THE CARTRIDGE'S OWN RUN
-- (round 157).
--
-- field.gen2RomTables.gearCards157 (src/import/Gen2Screens157.lua) holds the
-- three cards as the cartridge's PokeGear leaves them on screen, frame by
-- frame, with the sprite engine running: the card (its tiles, attributes and
-- palettes), the card pointer, the map's player icon (its walk cycle, step by
-- step) and cursor, the phone list's cells and submenus, the radio's needle
-- and station names.  This draws them and gives the cards the cartridge's
-- input:
--   MAP    UP / DOWN move the cursor through the region's landmarks
--          (PokegearMap_ContinueMap: past the last -> the first; Kanto's
--          first is VICTORY ROAD until the HALL OF FAME), the name follows
--   PHONE  the list has the cartridge's slots (wPhoneList, empty slots
--          dashed); 4 shown, UP / DOWN move the cursor then scroll; A opens
--          CALL / (DELETE) / CANCEL, the list's cursor hollow meanwhile
--   RADIO  UP / DOWN turn the knob 2 at a time (0 - top); a station's name
--          shows while the knob is on it
-- UP / DOWN held repeat the way JoyTextDelay does (the import's frames
-- between steps while held).
-- Nothing in this file holds cartridge data.
local Ppu = require("src.render.Gen2Ppu156")
local tableOf, codesOf = Ppu.tableOf, Ppu.codes

local M = {}

function M.tables(game)
  local d = game and game.data
  local R = d and d.field and d.field.gen2RomTables
  local T = R and R.gearCards157
  if type(T) ~= "table" or T.error or type(T.pool) ~= "table" or type(T.tiles) ~= "table" then return nil end
  return T
end

local function list(t)
  local o = {}
  if type(t) ~= "table" then return o end
  for i = 1, 64 do local v = tableOf(t, i) if v == nil then break end o[#o + 1] = v end
  return o
end

local function entry(e)
  return { tonumber(tableOf(e, 1)) or 0, tonumber(tableOf(e, 2)) or 0, tonumber(tableOf(e, 3)) or 0, tonumber(tableOf(e, 4)) or 0 }
end

local function put(tm, cell, cs)
  for i, c in ipairs(cs) do tm[cell + i - 1] = c end
end

local function encode(s)
  local Font = require("src.render.Font")
  return Font.encode(require("src.core.Strings")(tostring(s or "")))
end

-- held UP / DOWN: a step on the press, then on JoyTextDelay's schedule
local function heldStep(st, input, T)
  local held = T and T.radio and list(T.radio.held) or {}
  local first, every = tonumber(held[2]) or 15, tonumber(held[3]) or 5
  for _, b in ipairs({ "up", "down" }) do
    if input:wasPressed(b) then st.hold, st.holdT, st.holdN = b, 0, 0 return b end
  end
  if st.hold and input.isDown and input:isDown(st.hold) then
    st.holdT = st.holdT + 1
    local due = st.holdN == 0 and first or every
    if st.holdT >= due then st.holdT, st.holdN = 0, st.holdN + 1 return st.hold end
  else
    st.hold = nil
  end
  return nil
end

-- the card pointer (wPokegearCard = the card's column / 2)
local function arrowOam(T, card)
  local idx = math.floor((tonumber(card and card.iconX) or 0) / 2)
  local o = {}
  for _, e in ipairs(list(tableOf(T.arrow, idx))) do o[#o + 1] = entry(e) end
  return o
end

local function render(menu, key, F, tm, oam)
  local T = menu.g157T
  return Ppu.image(menu, key, function()
    return Ppu.render({
      bg = { tm = tm, at = codesOf(F.at), cols = 20 }, tiles = T.tiles, pool = T.pool,
      bgp = F.bgp, obp = F.obp, oam = oam, scx = 0, scy = 0, wx = 167, wy = 144,
      lcdc = tonumber(T.lcdc) or 0xE3 })
  end)
end

local function draw(img)
  if not img then return false end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, 0, 0)
  pcall(function() require("src.render.PaletteFX").markTrueColor(0, 0, 160, 144) end)
  return true
end

-- ------------------------------------------------------------ MAP
local function landmarkOf(menu)
  local ow = menu.game.overworld
  local def = ow and ow.map and ow.map.def
  return tonumber(def and def.landmark)
end

local function landmarks(menu)
  return ((menu.game.data.field or {}).townMap or {}).landmarks or {}
end

local function regionOf(T, L)
  local kf = tonumber(T.kanto)
  return (kf and L and L >= kf and tableOf(T.map, "kanto")) and "kanto" or "johto"
end

local function limits(menu, T, region)
  local R = tableOf(T.map, region)
  local hof = type(menu.game.save.hallOfFame) == "table" and #menu.game.save.hallOfFame > 0
  local l = (hof and tableOf(R, "limitsHof")) or tableOf(R, "limits")
  if type(l) ~= "table" then return nil end
  return tonumber(tableOf(l, "lo")), tonumber(tableOf(l, "hi"))
end

local function mapState(menu, T)
  local st = menu.g157map
  local L = landmarkOf(menu) or 1
  if not st or st.player ~= L then
    st = { player = L, cursor = L, t = 0 }
    menu.g157map = st
  end
  return st
end

local function drawMap(menu, T)
  local st = mapState(menu, T)
  local region = regionOf(T, st.player)
  local R = tableOf(T.map, region)
  if type(R) ~= "table" or type(R.frame) ~= "table" then return false end
  local F = R.frame
  local tm = codesOf(F.tm)
  local lm = landmarks(menu)
  local function at(L) local e = lm[L] or lm[tostring(L)] return e, tonumber(e and e.y), tonumber(e and e.x) end
  local ce = at(st.cursor)
  local starts = list(R.name)
  local name = ce and tostring(ce.name or "") or ""
  local k = 0
  for line in (name .. "\n"):gmatch("([^\n]*)\n") do
    k = k + 1
    local cell = tonumber(starts[k])
    if cell and #line > 0 then
      local cs = encode(line)
      local o = {}
      for n = 1, math.min(#cs, 20 - cell % 20) do o[n] = cs[n] end
      put(tm, cell, o)
    end
  end
  local oam = arrowOam(T, menu:current())
  -- the player icon, its walk cycle by the frames since the card opened
  local girl = menu.game.save.player and (menu.game.save.player.gender == "girl" or menu.game.save.player.gender == "female")
  local steps = list((girl and T.playerF) or T.player)
  local total = 0
  for _, s in ipairs(steps) do total = total + (tonumber(tableOf(s, "dur")) or 1) end
  local stepI = 1
  if total > 0 then
    local t = st.t % total
    for i, s in ipairs(steps) do
      local d = tonumber(tableOf(s, "dur")) or 1
      if t < d then stepI = i break end
      t = t - d
    end
  end
  local _, py, px = at(st.player)
  if py and steps[stepI] then
    for _, e in ipairs(list(tableOf(steps[stepI], "oam"))) do
      local v = entry(e)
      oam[#oam + 1] = { v[1] + py, v[2] + px, v[3], v[4] }
    end
  end
  local _, cy, cx = at(st.cursor)
  if cy then
    for _, e in ipairs(list(T.cursor)) do
      local v = entry(e)
      oam[#oam + 1] = { v[1] + cy, v[2] + cx, v[3], v[4] }
    end
  end
  local key = table.concat({ "map", region, st.cursor, st.player, stepI, tostring(girl), menu.index }, ",")
  return draw(render(menu, key, F, tm, oam))
end

local function updateMap(menu, T, input)
  local st = mapState(menu, T)
  st.t = st.t + 1
  local b = heldStep(st, input, T)
  if not b then return input:wasPressed("a") end
  local lo, hi = limits(menu, T, regionOf(T, st.player))
  if not (lo and hi) then return true end
  if b == "up" then
    st.cursor = st.cursor < hi and st.cursor + 1 or lo
  else
    st.cursor = st.cursor == lo and hi or st.cursor - 1
  end
  return true
end

-- ------------------------------------------------------------ PHONE
local function phoneState(menu)
  local st = menu.g157phone
  if not st then st = { cur = 0, scroll = 0 } menu.g157phone = st end
  return st
end

local function slots(menu, T)
  local P = T.phone
  local size = tonumber(P.size) or 10
  local out = {}
  local Gen2Commands = require("src.script.Gen2Commands")
  local registered = menu.game.save.g2Phone
  local ids = {}
  -- r158: the slots in wPhoneList's order, holes included (Gen2Commands.phoneSlots)
  local okS, sl = pcall(Gen2Commands.phoneSlots, menu.game.save)
  if okS and type(sl) == "table" then
    for i = 1, size do if sl[i] and sl[i] ~= 0 then ids[i] = sl[i] end end
  elseif type(registered) == "table" then
    for id, on in pairs(registered) do if on and type(id) == "number" then ids[#ids + 1] = id end end
    table.sort(ids)
  end
  for i = 1, size do
    local id = ids[i]
    if id then
      local name, role = Gen2Commands.phoneName(menu.game.data, id)
      local c = Gen2Commands.phoneContact(menu.game.data, id)
      out[i] = { id = id, name = name or "?", class = c and c.class and role or nil }
    end
  end
  return out, size
end

local function drawPhone(menu, T)
  local P = T.phone
  if type(P) ~= "table" or type(P.frame) ~= "table" then return false end
  local st = phoneState(menu)
  local F = P.frame
  local tm = codesOf(F.tm)
  local at = codesOf(F.at)
  local S, size = slots(menu, T)
  local step = tonumber(P.step) or 40
  local nameCell, classCell, curCell = tonumber(P.nameCell), tonumber(P.classCell), tonumber(P.cursorCell)
  local dash = {}
  local dc = codesOf(P.dash)
  for i = 0, #(P.dash or "") / 2 - 1 do dash[#dash + 1] = dc[i] end
  local keyP = { "phone", st.cur, st.scroll, st.sub and st.sub.n or 0, st.sub and st.sub.i or 0, menu.index }
  for k = 0, (tonumber(P.slots) or 4) - 1 do
    local c = S[st.scroll + k + 1]
    if c then
      put(tm, nameCell + k * step, encode(c.name .. ":"))
      if c.class and classCell then put(tm, classCell + k * step, encode(c.class)) end
      keyP[#keyP + 1] = c.id
    else
      put(tm, nameCell + k * step, dash)
      keyP[#keyP + 1] = "-"
    end
  end
  -- no service on this map (its header's palette byte, high nibble)
  local ow = menu.game.overworld
  local def = ow and ow.map and ow.map.def
  if def and math.floor((tonumber(def.mapPalette) or 0) / 16) % 16 ~= 0 then
    for cell, t in tostring(P.noService or ""):gmatch("(%d+)=(%x%x)") do tm[tonumber(cell)] = tonumber(t, 16) end
    keyP[#keyP + 1] = "ns"
  end
  if st.scroll + st.cur < size then
    tm[curCell + st.cur * step] = st.sub and tonumber(P.cursorHollow) or tonumber(P.cursorOn)
  end
  if st.sub then
    local sub = tableOf(P.sub, st.sub.n)
    if type(sub) == "table" then
      for cell, t, a in tostring(sub.box or ""):gmatch("(%d+)=(%x%x)(%x%x)") do
        tm[tonumber(cell)] = tonumber(t, 16)
        at[tonumber(cell)] = tonumber(a, 16)
      end
      local cur = sub.cur or {}
      local c0, cs = tonumber(tableOf(cur, "cell")), tonumber(tableOf(cur, "step")) or 40
      if c0 then
        tm[c0] = tonumber(tableOf(cur, "off")) or 0x7F
        tm[c0 + st.sub.i * cs] = tonumber(tableOf(cur, "on")) or 0xED
      end
    end
  end
  local key = table.concat(keyP, ",")
  return draw(Ppu.image(menu, key, function()
    return Ppu.render({
      bg = { tm = tm, at = at, cols = 20 }, tiles = T.tiles, pool = T.pool,
      bgp = F.bgp, obp = F.obp, oam = arrowOam(T, menu:current()), scx = 0, scy = 0, wx = 167, wy = 144,
      lcdc = tonumber(T.lcdc) or 0xE3 })
  end))
end

local function updatePhone(menu, T, input)
  local st = phoneState(menu)
  local S, size = slots(menu, T)
  local shown = tonumber(T.phone.slots) or 4
  local function beep(n) pcall(require("src.core.Sound").play, menu.game.data, n or "Press_AB") end
  if st.sub then
    if input:wasPressed("b") then beep() st.sub = nil return true end
    local b = heldStep(st, input, T)
    if b == "up" and st.sub.i > 0 then st.sub.i = st.sub.i - 1
    elseif b == "down" and st.sub.i < st.sub.n - 1 then st.sub.i = st.sub.i + 1 end
    if input:wasPressed("a") then
      beep()
      local c = S[st.scroll + st.cur + 1]
      local row = st.sub.i
      local n = st.sub.n
      st.sub = nil
      if c and row == 0 then
        menu:startPhoneCall(c)
      elseif c and n == 3 and row == 1 then
        local ask = menu.game.data.text and (menu.game.data.text._PokegearAskDeleteText or menu.game.data.text.PokegearAskDeleteText)
        local function drop() require("src.script.Gen2Commands").phoneList(menu.game.save)[c.id] = nil end
        if type(ask) == "string" then
          menu.game.stack:push(require("src.render.TextBox").new(menu.game, ask, nil, {
            choice = function(yes) if yes then drop() end end }))
        else
          drop()
        end
      end
    end
    return true
  end
  if input:wasPressed("b") then return false end
  local b = heldStep(st, input, T)
  if b == "up" then
    if st.cur > 0 then st.cur = st.cur - 1 elseif st.scroll > 0 then st.scroll = st.scroll - 1 end
  elseif b == "down" then
    if st.cur < shown - 1 then st.cur = st.cur + 1 elseif st.scroll + shown < size then st.scroll = st.scroll + 1 end
  end
  if input:wasPressed("a") then
    local c = S[st.scroll + st.cur + 1]
    if c then
      beep()
      local Gear = require("src.ui.PokegearMenu")
      st.sub = { n = Gear.canDeleteContact(c) and 3 or 2, i = 0 }
    end
  end
  return true
end

-- ------------------------------------------------------------ RADIO
local function radioState(menu)
  local st = menu.g157radio
  if not st then st = { knob = 0 } menu.g157radio = st end
  return st
end

local function radioNames(menu, T)
  local L = landmarkOf(menu)
  local kanto = regionOf(T, L) == "kanto"
  local save = menu.game.save
  local flags = save.flags or {}
  local expn = flags.ENGINE_EXPN_CARD == true or flags.EVENT_GOT_EXPN_CARD == true
  local key = (kanto and "kanto" or "johto") .. (expn and "Expn" or "")
  return tableOf(T.radio.names, key) or {}
end

function M.radioStation(menu)
  local T = M.tables(menu.game)
  if not (T and T.radio) then return nil end
  local st = radioState(menu)
  return tableOf(radioNames(menu, T), st.knob)
end

local function drawRadio(menu, T)
  local Rd = T.radio
  if type(Rd) ~= "table" or type(Rd.frame) ~= "table" then return false end
  local st = radioState(menu)
  local F = Rd.frame
  local tm = codesOf(F.tm)
  local nm = tableOf(radioNames(menu, T), st.knob)
  local cell = tonumber(Rd.nameCell)
  if nm and cell then
    local cs = codesOf(nm)
    for i = 0, #nm / 2 - 1 do tm[cell + i] = cs[i] end
  end
  local oam = arrowOam(T, menu:current())
  for _, e in ipairs(list(Rd.needle)) do
    local v = entry(e)
    oam[#oam + 1] = { v[1], v[2] + st.knob, v[3], v[4] }
  end
  local key = table.concat({ "radio", st.knob, tostring(nm), menu.index }, ",")
  return draw(render(menu, key, F, tm, oam))
end

local function updateRadio(menu, T, input)
  local st = radioState(menu)
  local b = heldStep(st, input, T)
  local step, top = tonumber(T.radio.step) or 2, tonumber(T.radio.max) or 80
  if b == "up" and st.knob < top then st.knob = st.knob + step end
  if b == "down" and st.knob > 0 then st.knob = st.knob - step end
  return b ~= nil
end

-- ------------------------------------------------------------ entry points
-- PokegearMenu's card drawing; false = not drawn (the old drawing runs)
function M.draw(menu, id)
  local T = M.tables(menu.game)
  if not T then return false end
  menu.g157T = T
  if id == "MAP" then return drawMap(menu, T) end
  if id == "PHONE" then return drawPhone(menu, T) end
  if id == "RADIO" then return drawRadio(menu, T) end
  return false
end

-- the card pointer alone (the clock card): its sprites over what is drawn
function M.drawArrow(menu)
  local T = M.tables(menu.game)
  if not T then return false end
  local R = tableOf(T.map, "johto")
  local obp = R and R.frame and R.frame.obp
  local oam = arrowOam(T, menu:current())
  if #oam == 0 or not obp then return false end
  local key = "arrow" .. menu.index
  local img = Ppu.image(menu, key, function()
    local data = love.image.newImageData(160, 144)
    local cols = Ppu.palList(obp)
    for n = #oam, 1, -1 do
      local e = oam[n]
      local idx = tableOf(T.tiles, 512 + (math.floor(e[4] / 8) % 2 == 1 and 256 or 0) + e[3])
      local px = Ppu.pixelsOf(idx and tableOf(T.pool, idx))
      if px then
        for yy = 0, 7 do
          for xx = 0, 7 do
            local tx = math.floor(e[4] / 32) % 2 == 1 and 7 - xx or xx
            local ty = math.floor(e[4] / 64) % 2 == 1 and 7 - yy or yy
            local c = px[ty * 8 + tx + 1]
            local X, Y = e[2] - 8 + xx, e[1] - 16 + yy
            if c ~= 0 and X >= 0 and X < 160 and Y >= 0 and Y < 144 then
              local col = cols[(e[4] % 8) * 4 + c + 1]
              data:setPixel(X, Y, col[1], col[2], col[3], 1)
            end
          end
        end
      end
    end
    return data
  end)
  if not img then return false end
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(img, 0, 0)
  return true
end

-- PokegearMenu's input for the card; true = handled (the menu's own
-- handling for that card is skipped)
function M.update(menu, id, input)
  local T = M.tables(menu.game)
  if not T then return false end
  if id == "MAP" and tableOf(T.map, "johto") then return updateMap(menu, T, input) end
  if id == "PHONE" and T.phone then return updatePhone(menu, T, input) end
  if id == "RADIO" and T.radio then return updateRadio(menu, T, input) end
  return false
end

return M
