-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-9 (-- xdnat9): THE MONEY WINDOW that 40.67 / 40.68 open and close (XdNat8 keeps s.money67 =
-- { x, y } while it is up; before this round it was counted, not drawn). Env XDNAT9=0 = before.
-- FROM CODE (start.dol USA):
--   * 40.67 -> 0x8005EB6C: process 0xD8 started (0x8010EE54 (0xD8, 0)), then placed at the script's (x, y)
--     (0x8010EFEC (0xD8, x, y)); 40.68 -> 0x8005EB48: 0x8010ED88 (0xD8) ends it. 0xD8's window row (0x802FC8F0 +
--     0xD8 * 0x1C = 20000000 00000658 0 ...): element group 1, first element 0x658, home (0, 0), NO open / close
--     animation and no callbacks -> it appears and goes at once.
--   * Its chain (Xd21MenuImport, cache xd_r21): 0x658 part 721 at (158, 0) 24 x 38 (the right cap), 0x659 part 722 at
--     (51, 0) 107 x 38 (the middle, stretched), 0x65A no part at (0, 0) 51 x 38, 0x65B no part at (45, 10) 117 x 18;
--     0x65A / 0x65B carry the element callback 0x8005E95C, which for process 0xD8 draws:
--       0x65A: the picture part 0x2D3 (51 x 38, the money plate's left piece) through 0x80115160 at the element's spot;
--       0x65B: the player's money (0x8014D6E0 (0, 0xC, 0) - 0xD for the coupon window 0x102, part 0x2F9) formatted into
--              string buffer 0x50 (0x80155144) and printed as message 0x434E ("\1\7\1i": that buffer) RIGHT-ALIGNED: x =
--              the element's end - the text's width (0x80107554), y = the element's top (0x80108464, colour -1 = white).
--   The digit grouping is the port's (Xd46Pda.commas, as the MART money plate Xd30Mart.drawMoney49 - Dolphin g49s2 "5,000");
--   the font is the MART plate's (Xd30Mart.FONT). Not filmed against Dolphin (no Dolphin state in a money room).
-- Hook: Xd7Ui.install -> M.installEvents(field.events, field) (one line, "-- xdnat9"): drawn after the field's events.

local M = {}
M.ON = not (os.getenv and os.getenv("XDNAT9") == "0")
M.WIN = 0xD8
M.EL = { icon = 0x65A, money = 0x65B }
M.PART = { [0xD8] = 0x2D3, [0x102] = 0x2F9 } -- 0x8005E9A0 / 0x8005EA3C: the left piece of each window
-- xdnat10: vs Dolphin (kit xd/nat10 state m2talk, story 990, M2_hotel_1F talk_170_ojisan1 -> YES): the plate's place and
-- size match (within ~3 px of 640); the digits are the thin MESSAGE font (font 0), not the MART plate's bold font 1 - font 1
-- drew them ~25 % too wide, font 0 ~14 % (the message 0x434E text context's size not read). XDNAT10MF=1 = font 1 (before).
M.FONT = tonumber(os.getenv and os.getenv("XDNAT10MF") or "") or 0 -- xdnat10: was 1
-- xdnat11: READ - message 0x434E is "0xFFFF 07 03, 0xFFFF 69" on the disc (common_rel, every table): code 7 = FONT 3 (cell
-- 18; 0x80154AC4 -> slot +0x20, 0x80107200), the thin digit face at start.dol 0x355630 - the cached text drops the
-- argument (FieldImport.commonText decodes without MSG_ARGS30.keep). Font 3 is not in caches <= v39 (UiAssets.findFonts
-- wants a space as the first row; font 3 starts at '!'): Xd7Import.MORE_FONTS (NEXT CACHE) imports it. With it in the
-- cache M.FONT3 is drawn as the game does (scale 1, top of the element). Without it (RECONSTRUCTED from the two fonts'
-- rows): font 0 at FALLBACK_SCALE = 56 / 65 (the glyph widths of "21,964": font 3 56, font 0 65) and FALLBACK_DY = -2
-- (font 3's ink rows 4..17 of the cell vs font 0's 6..22 scaled). XDNAT11MF=0 = the xdnat10 drawing (font 0, scale 1).
M.FONT3 = 3 -- xdnat11
M.FALLBACK_SCALE, M.FALLBACK_DY = 56 / 65, -2 -- xdnat11
M.NAT11 = not (os.getenv and os.getenv("XDNAT11MF") == "0") and not (os.getenv and os.getenv("XDNAT10MF")) -- xdnat11
-- xdnat11: (pure) the font, scale and y nudge for the money text given the fonts the cache holds
function M.textStyle(fonts)
  if not M.NAT11 then return M.FONT, 1, 0 end
  if fonts and fonts[M.FONT3] then return M.FONT3, 1, 0 end
  return 0, M.FALLBACK_SCALE, M.FALLBACK_DY
end
M.stats = { drawn = 0, opened = 0 }

-- (pure) the money text and where it starts: right-aligned in the element (x, w), at its top
function M.moneyText(money, x, w, widthOf)
  local t = require("src.xd.Xd46Pda").commas(math.max(0, math.floor(tonumber(money) or 0)))
  return t, x + math.abs(w) - (widthOf and widthOf(t) or 0)
end

-- the window instance for the scripts' s.money67 (opened once per open; placed at the script's spot)
function M.inst(s, doc)
  local m = s and s.money67
  if not m then s._money9 = nil; return nil end
  local c = s._money9
  if c and c.m == m then return c.inst end
  local W = require("src.xd.Xd21Win")
  local i = W.open(doc, M.WIN)
  if not i then return nil end
  i.obj.x, i.obj.y = m.x or 0, m.y or 0 -- 0x8010EFEC: the process's place
  i.home = { i.obj.x, i.obj.y }
  s._money9 = { m = m, inst = i }
  M.stats.opened = M.stats.opened + 1
  return i
end

function M.draw(field, L)
  if not M.ON then return false end
  local s = field and field.scripts
  if not (s and s.money67) then if s then s._money9 = nil end; return false end
  local W = require("src.xd.Xd21Win")
  local doc = W.doc(field.cache)
  if not doc then return false end
  local okU, ui = pcall(require("src.xd.Xd7Ui").get, field)
  if not (okU and ui and ui.g) then return false end
  local gu = require("src.xd.Xd24Msg").fontUi(ui)
  if not (gu and gu:font(M.FONT)) then return false end
  local fnt, fsc, fdy = M.textStyle(gu.fonts) -- xdnat11
  local i = M.inst(s, doc)
  if not i then return false end
  local money = s.state and s.state.money or 0
  ui.g:begin(L)
  local ok = pcall(W.draw, ui.f or field, i, 0, 0, 1, {
    other = function(el, x, y, w, h, a)
      if el.i == M.EL.icon then
        W.drawPart(ui.f or field, doc, M.PART[M.WIN], x, y, w, h, { 255, 255, 255, math.floor(255 * a) }, 0, 0, 1)
      elseif el.i == M.EL.money then
        local t, tx = M.moneyText(money, x, w, function(str) return gu:textWidth(fnt, str) * fsc end) -- xdnat11: was M.FONT, scale 1
        gu:text(fnt, t, tx, y + fdy, { scale = fsc, color = { 1, 1, 1, a } }) -- xdnat11
      end
    end })
  ui.g:finish()
  love.graphics.setColor(1, 1, 1, 1)
  if ok then M.stats.drawn = M.stats.drawn + 1 end
  return ok
end

function M.installEvents(ev, field)
  if not ev or ev._xdnat9 then return end
  ev._xdnat9 = true
  local oDraw = ev.draw
  ev.draw = function(e, L, ...)
    local r = oDraw(e, L, ...)
    pcall(function() require("src.xd.XdNat12").draw(field, L) end) -- xdnat12: the 0xC1 window (40.61 / 40.62)
    pcall(M.draw, field, L)
    return r
  end
end

function M.hudLine()
  return ("xdnat9: money window opened %d drawn %d"):format(M.stats.opened, M.stats.drawn)
end

return M
