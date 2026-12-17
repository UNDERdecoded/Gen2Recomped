-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ MENUS IN THE GAME'S LOOK (front round 10). Called from single "-- front r10" lines in the
-- COLOSSEUM+ files (the PLUS agent owns them):
--   * the FIELD MOVES window over the party's action window (plus/hm/HmPartyMenu): round 8 drew a second copy
--     of window 0x6B (a frame for four rows) above the game's one, whatever the number of moves. The game's
--     own party windows come in two sizes - 0x6B (four rows: SUMMARY / SWITCH / ITEMS / CANCEL, frame 127
--     high, rows every 24-25 px from +14) and 0x6C / 0x6D / 0x108 / 0x10F (three rows, frame sprites 114 / 983
--     104 high, rows at +19 every 24 px, text x 454). The field moves now get a window of that 3-row art
--     sized to their own rows: the frame's top and bottom kept, its middle stretched (RECONSTRUCTED: the game
--     has no 1- or 2-row window of this kind), its bottom 4 px over 0x6B's top, the rows at the game's x / pitch;
--   * the game's spelling in + texts (plus/PlusContent.text): the series' word with the game's accented glyph
--     (POKeMON / POKEMON / Pokemon / Pokémon -> POKéMON, POKe -> POKé in POKé BALL / POKé COUPON / POKé MART) -
--     the game's font has the glyph (its own texts use it).

local M = {}

M.WIN3 = 0x10F           -- a three-row party action window (its frame art)
M.ACTION = 0x6B          -- the four-row one the field moves sit over
M.ROW_PITCH, M.ROW_TOP, M.ROW_X, M.ROW_H = 24, 19, 454, 18 -- window 0x10F's rows (elements 1322-1324)
M.GAP = 4
M.stats = { fieldMoves = 0, texts = 0 }

-- the frame's pieces of window 0x10F: left cap, middle, right cap (pure on the layout document)
function M.frame(W)
  local out = {}
  for _, el in ipairs(W:elements(M.WIN3)) do
    local e = el.e
    if e.s and e.s > 0 and e.h >= 80 then out[#out + 1] = e end
  end
  table.sort(out, function(a, b) return a.x < b.x end)
  return out
end

-- the box of n rows above the action window: top y, height (pure)
function M.box(n, actionTop)
  local h = M.ROW_TOP * 2 + M.ROW_H + M.ROW_PITCH * (math.max(1, n) - 1)
  return actionTop - M.GAP - h, h
end

-- one frame piece drawn over height h: its top and bottom kept (min of 40 px / half), the middle stretched
local function sliced(W, ui, e, y, h)
  local tex, sp = W:sprite(e.s)
  if not (tex and sp) then return end
  local aw = math.abs(e.w)
  local cut = math.min(40, math.floor(h / 2), math.floor(sp.h / 2))
  local g = love.graphics
  local function piece(sy, sh, dy, dh)
    if sh <= 0 or dh <= 0 then return end
    if e.w < 0 then
      g.push(); g.translate(e.x + aw, 0); g.scale(-1, 1)
      ui:drawRect(tex, sp.x, sp.y + sy, sp.w, sh, 0, dy, aw, dh)
      g.pop()
    else
      ui:drawRect(tex, sp.x, sp.y + sy, sp.w, sh, e.x, dy, aw, dh)
    end
  end
  piece(0, cut, y, cut)
  piece(cut, sp.h - 2 * cut, y + cut, h - 2 * cut)
  piece(sp.h - cut, cut, y + h - cut, cut)
end

-- front r12: a label's horizontal squeeze to fit avail (pure; 1 = fits, floor 0.6)
M.RIGHT_PAD = 36 -- the game rows keep about this much room to the frame (SUMMARY in 0x6B)
function M.squeeze(w, avail)
  if not (w and avail) or w <= 0 or avail <= 0 or w <= avail then return 1 end
  return math.max(0.6, avail / w)
end

-- HmPartyMenu's draw: the field moves' own window; true when drawn (the caller then skips its round-8 copy)
function M.fieldMoves(W, ui, L, u, titleOf, PA)
  if M.OFF or not (W and ui and u and u.plusMoves and W:window(M.WIN3) and W:window(M.ACTION)) then return false end
  local fr = M.frame(W)
  if #fr == 0 then return false end
  local actionTop = math.huge
  for _, el in ipairs(W:elements(M.ACTION)) do if el.e.s and el.e.s > 0 then actionTop = math.min(actionTop, el.e.y) end end
  if actionTop == math.huge then return false end
  local n = #u.plusMoves
  local top, h = M.box(n, actionTop)
  ui:begin(L)
  love.graphics.setColor(1, 1, 1, 1)
  for _, e in ipairs(fr) do sliced(W, ui, e, top, h) end
  local th = ui:lineHeight(1)
  local K = require("src.colosseum.field.FieldSkin")
  for k = 1, n do
    local hm = u.plusMoves[k]
    local y = top + M.ROW_TOP + M.ROW_PITCH * (k - 1)
    local label = hm and titleOf and titleOf(hm) or ""
    local sel = k == u.fm
    -- front r12: a long name (ROCK SMASH) ran past the frame's right edge: squeezed to the frame (as the P*DA lines)
    local fx1 = -math.huge
    for _, e in ipairs(fr) do fx1 = math.max(fx1, e.x + math.abs(e.w)) end
    local sq = M.squeeze(ui:textWidth(1, label), fx1 - M.ROW_X - M.RIGHT_PAD)
    love.graphics.push(); love.graphics.translate(M.ROW_X, 0); love.graphics.scale(sq, 1); love.graphics.translate(-M.ROW_X, 0)
    ui:text(1, label, M.ROW_X, y + (M.ROW_H - th) / 2, { color = sel and PA.GOLD or PA.WHITE, shadow = PA.SHADOW })
    love.graphics.pop()
    if sel then K.hand(ui, M.ROW_X - 14, y + M.ROW_H / 2, 0.42) end
  end
  ui:finish()
  M.stats.fieldMoves = M.stats.fieldMoves + 1
  return true
end

-- the game's spelling in a + text line (pure); tables (pages) are done line by line
M.WORDS = {
  { "POK[eE]MON", "POK\195\169MON" }, { "Pokemon", "POK\195\169MON" }, { "Pok\195\169mon", "POK\195\169MON" },
  { "POKe ", "POK\195\169 " }, { "POKE BALL", "POK\195\169 BALL" }, { "Poke Ball", "POK\195\169 BALL" },
  { "Pok\195\169 Ball", "POK\195\169 BALL" },
}
function M.gameText(s)
  if M.OFF then return s end
  if type(s) == "table" then
    local out = {}
    for k, v in pairs(s) do out[k] = M.gameText(v) end
    return out
  end
  if type(s) ~= "string" then return s end
  local n0 = s
  for _, w in ipairs(M.WORDS) do s = s:gsub(w[1], w[2]) end
  if s ~= n0 then M.stats.texts = M.stats.texts + 1 end
  return s
end

return M
