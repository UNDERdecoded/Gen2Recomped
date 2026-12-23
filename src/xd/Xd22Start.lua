-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 22 (XD-MENUS): OPTIONS IN THE START MENU (the port's row; XD's START has none).
--
-- The START menu is the disc's window 0x57 (with the P*DA) / 0x58 (without): POKeMON, (P*DA,) ITEMS, SAVE,
-- EXIT (Xd12Menu / Xd10Menu.drawStart21). The port adds OPTIONS before EXIT - the slot the Colosseum port
-- gives it in its own field menu (ui/colosseum/ColoOptionsMenu) - built from the window's own pieces:
--   * EXIT's row (every element within its band: the grey capsule 0xAF, the red capsule 0xAC, the dot
--     0xB4, the text slot, the arrow 0x2E5) is copied at EXIT's place for OPTIONS (its text slot gets a
--     port text id no disc message uses: the label comes from the caller's list - the title's own word
--     17487 "OPTIONS"); EXIT's row and everything under it (the plate's bottom cap) move one row down
--     (the row pitch = EXIT's text y - the row above's, 36); the plate's middle piece that ends where the
--     cap starts is copied one pitch lower, so the plate grows by a row.
--   * each copy sits right before the piece it copies, so the rows by picture part (Xd21Win.byPart) count
--     OPTIONS before EXIT. The disc's tables are not changed (copies only).
-- Pure (no love.*).

local M = {}
M.EXIT_TEXT = 17051
M.OPT_TEXT = 0x7FF22 -- the port's text id (no disc message uses it)
M.ROW_H = 34         -- a row piece is at most this tall (the grey capsule); the plate pieces are taller

local function copy(e) local o = {}; for k, v in pairs(e) do o[k] = v end; return o end

-- chain = { {i, e}, ... } (Xd21Win.chain) -> the chain with the OPTIONS row, the pitch; nil when EXIT is missing
function M.augment(chain, exitText, optText)
  exitText, optText = exitText or M.EXIT_TEXT, optText or M.OPT_TEXT
  if type(chain) ~= "table" then return nil end
  local exit, prevY
  for _, c in ipairs(chain) do if c.e.part == 0 and c.e.text == exitText then exit = c end end
  if not exit then return nil end
  local ey = exit.e.y
  for _, c in ipairs(chain) do
    if c.e.part == 0 and c.e.text ~= 0 and c.e.y < ey and (not prevY or c.e.y > prevY) then prevY = c.e.y end
  end
  local pitch = prevY and (ey - prevY) or 36
  if pitch <= 0 then pitch = 36 end
  local function inRow(e) return math.abs(e.h) <= M.ROW_H and e.y >= ey - 8 and e.y <= ey + 4 end
  local rowTop = ey
  for _, c in ipairs(chain) do if inRow(c.e) and c.e.y < rowTop then rowTop = c.e.y end end
  -- the plate's bottom: the lowest-starting tall piece at / under the row's top
  local capY
  for _, c in ipairs(chain) do
    if not inRow(c.e) and c.e.y >= rowTop - 2 and math.abs(c.e.h) > M.ROW_H then capY = capY and math.min(capY, c.e.y) or c.e.y end
  end
  local out = {}
  for _, c in ipairs(chain) do
    local e = c.e
    if inRow(e) then
      local o = copy(e)
      if o.part == 0 and o.text == exitText then o.text = optText end
      out[#out + 1] = { i = 0x10000 + c.i, e = o, opt22 = true }
      local s = copy(e); s.y = e.y + pitch
      out[#out + 1] = { i = c.i, e = s }
    elseif e.y >= rowTop - 2 then
      local s = copy(e); s.y = e.y + pitch
      out[#out + 1] = { i = c.i, e = s }
    else
      out[#out + 1] = c
      if capY and math.abs(e.h) > M.ROW_H and e.h > 0 and e.y + e.h == capY then
        local s = copy(e); s.y = e.y + pitch
        out[#out + 1] = { i = 0x20000 + c.i, e = s, opt22 = true }
      end
    end
  end
  -- the chain's last element keeps the end flag (0x40) only on the last one
  for k, c in ipairs(out) do
    local f = c.e.f or 0
    local last = math.floor(f / 64) % 2 == 1
    if last and k < #out then local o = copy(c.e); o.f = f - 64; c.e = o end
  end
  return out, pitch
end

return M
