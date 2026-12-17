-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE E-MAIL PICTURE VIEWER (round 29), over field/Mail28's page. FROM CODE:
--   * window 0x74 (one mail, 0x8004D9C0) runs in a loop: when the window
--     returns a choice (A) the loop asks 0x801D16F0 for the mail's +0x18 word;
--     non-zero -> the viewer 0x8004E9C0, zero -> the mail stays open (round 28
--     closed the mail on A). B (the window's -1) leaves the mail.
--   * the viewer: the +0x18 word is an ARCHIVE id (Mail29Import); window 0x77
--     is shown while it is loaded and released after. Its elements' callbacks:
--       0x8004E2E0 (the two arrows, sprite 329): shown only when the archive
--         holds two pictures or more (entries whose loader type is 9);
--       0x8004E440 (the frame, sprite 330): shown when it holds one or more;
--       0x8004E180 (an 18-high text): one mark per picture, message 14030 in
--         0xE6AA00 for the current one, 14031 in 0xAAAAAA for the others,
--         centred in the element's width (widths from 0x800FA444);
--       0x8004E144 (sprite 335): its +0x70 angle grows by pi / 6 each call and
--         wraps at 2 pi (a turning mark - behind the picture once loaded);
--       0x8004E510 (the last element, 320 x 240): the current picture.
--     The USA disc's three attached archives hold one picture each: no arrows.
-- RECONSTRUCTED: the viewer closes on A or B (the window runner's return; no
-- other input is read by 0x8004E9C0); the picture fills its element's box
-- (0x800D61E4 is given the element's +0x54 / +0x56).

local M27 = require("src.colosseum.field.Mail27")

local M = {}
M.WIN = 0x77
M.MARK_ON, M.MARK_OFF = 14030, 14031
M.COLOR_ON = { 0xE6 / 255, 0xAA / 255, 0, 1 }
M.COLOR_OFF = { 0xAA / 255, 0xAA / 255, 0xAA / 255, 1 }
M.TURN, M.TURN_WRAP = math.pi / 6, 2 * math.pi
M.DATA = "data/generated/colosseum_mail29.lua"
M.stats = { opened = 0, stayed = 0, drawn = 0 }

local docCache = setmetatable({}, { __mode = "k" })
function M.doc(f)
  local cache = f and f.cache
  if not cache then return nil end
  local d = docCache[cache]
  if d == nil then
    local ok, v = pcall(function() return cache:loadLua(M.DATA) end)
    d = ok and type(v) == "table" and v or false
    docCache[cache] = d
  end
  return d or nil
end

-- the mail's attached archive id (0x801D16F0), or nil
function M.attach(f, id)
  local r = M27.row(f, id)
  local a = r and r.attach
  if not a or a == 0 or a == 0xFFFFFFFF then return nil end
  return a
end

-- the pictures of an attached archive (one per picture archive on the USA disc)
function M.pictures(f, a)
  local d = M.doc(f)
  local p = d and d.pictures and d.pictures[a]
  return p and { p } or {}
end

-- window 0x74's A / window 0x77's keys; true = handled
local AK = { ["return"] = true, space = true, z = true, kpenter = true }
local BK = { escape = true, backspace = true, x = true }
function M.viewKey(f, pg, key)
  if pg.pic29 then
    local n = #M.pictures(f, pg.pic29.a)
    if AK[key] or BK[key] then pg.pic29 = nil
    elseif n >= 2 and (key == "left" or key == "q" or key == "leftshoulder") then pg.pic29.k = (pg.pic29.k - 2) % n + 1
    elseif n >= 2 and (key == "right" or key == "e" or key == "rightshoulder") then pg.pic29.k = pg.pic29.k % n + 1 end
    return true
  end
  if AK[key] then
    local a = M.attach(f, pg.open)
    if a then pg.pic29 = { a = a, k = 1, angle = 0 }; M.stats.opened = M.stats.opened + 1
    else M.stats.stayed = M.stats.stayed + 1 end
    return true
  end
  return false
end

-- window 0x77 over the open mail
function M.viewDraw(f, W, ui, pg)
  local pc = pg.pic29
  if not pc then return end
  local M28 = require("src.colosseum.field.Mail28")
  local winTex = W:windowTexture(M.WIN)
  local pics = M.pictures(f, pc.a)
  local n = #pics
  local g = love.graphics
  pc.angle = pc.angle + M.TURN
  if pc.angle >= M.TURN_WRAP then pc.angle = pc.angle - M.TURN_WRAP end
  for _, el in ipairs(W:elements(M.WIN)) do
    local e = el.e
    if e.cb and e.s == 329 then
      if n >= 2 then M28.drawEl(W, ui, e, 1, winTex) end
    elseif e.cb and e.s == 330 then
      if n >= 1 then M28.drawEl(W, ui, e, 1, winTex) end
    elseif e.cb and e.s == 335 then
      g.push()
      g.translate(e.x + e.w / 2, e.y + e.h / 2); g.rotate(pc.angle); g.translate(-e.w / 2, -e.h / 2)
      local s = {}; for k, v in pairs(e) do s[k] = v end
      s.x, s.y = 0, 0
      M28.drawEl(W, ui, s, 1, winTex)
      g.pop()
    elseif e.cb and (e.s or 0) == 0 and e.h <= 20 then
      -- the marks, centred in the element's width
      local on, off = W:label(M.MARK_ON, ui, 1) or "o", W:label(M.MARK_OFF, ui, 1) or "-"
      local won, woff = ui:textWidth(1, on), ui:textWidth(1, off)
      local total = n > 0 and (won + woff * (n - 1)) or 0
      local x = e.x + e.w / 2 - total / 2
      local th = ui:lineHeight(1)
      for k = 1, n do
        local cur = k == pc.k
        local c = cur and M.COLOR_ON or M.COLOR_OFF
        ui:text(1, cur and on or off, x, e.y + (e.h - th) / 2, { color = c })
        x = x + (cur and won or woff)
      end
    elseif e.cb and (e.s or 0) == 0 then
      local p = pics[pc.k]
      local img = p and ui:image(p.file)
      if img then
        g.setColor(1, 1, 1, 1)
        g.draw(img, e.x, e.y, 0, e.w / p.w, e.h / p.h)
        M.stats.drawn = M.stats.drawn + 1
      end
    else
      M28.drawEl(W, ui, e, 1, winTex)
    end
  end
  g.setColor(1, 1, 1, 1)
end

function M.install()
  local M28 = require("src.colosseum.field.Mail28")
  M28.viewKey = M.viewKey
  M28.viewDraw = M.viewDraw
end

return M
