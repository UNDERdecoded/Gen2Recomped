-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 51 (XD-MENUS, -- xd51m): THE TEXT CODES 0x07 (FONT) AND 0x53 (ALIGN).
-- READ (start.dol; kit scratch_claude/xd/menus51): the text slot's control-code table 0x80404710 (FORMATS "The text slot
-- renderer") has row 7 = flags 0x18 (typing + drawing), handler 0x80154AC4: the argument byte -> slot +0x20 (a font id),
-- then 0x80107200 looks the id up in the font list ([r13 - 0x7AD8] + 0x20, 8-byte rows: id, cell width, cell height,
-- the font) and sets the line spacing +0x42 (font 0: 11 (15 Japanese), fonts 1 / 3: 6, others from the cell height).
-- The font list (RAM, title state): id 0 cell 22, id 1 cell 18, id 3 cell 18, id 2 / 4 cell 13. Row 0x53 = handler
-- 0x801536F0: the argument -> slot +0x4C, then 0x80107050 places the line: 0 left, 1 centred ((w - text) / 2), 2 right.
-- The menus' labels carry "0xFFFF 07 01" (the title's CONTINUE / VS MODE / EXIT, OPTIONS' Sound / Stereo / Mono /
-- Rumble Feature / On / Off / EXIT: RAM of the title state) = font 1, the heavier face - the "bold and larger" words in
-- Dolphin. Measured (kit menus51 Dolphin t50opt f193 / f400, ink widths): CONTINUE 107 px (font 1: 110), EXIT 43 / 44
-- (46), Rumble Feature 165 (168), the help lines 445 / 430 (font 0: 448 / 434): scale 1 for both fonts.
-- The v30 cache (MsgTable.ARG_BYTES) drops the argument bytes and keeps "\1\7" / "\1S": the font argument is not in
-- the cached text. RECONSTRUCTED until a cache keeps it: "\1\7" = M.FONT7 (1, the menus' value).

local M = {}
M.ON = true
M.FONT7 = 1                       -- the argument the menus use (READ: RAM); the cache has no argument
M.SPACING = { [0] = 11, [1] = 6, [3] = 6 } -- 0x80107200: +0x42 per font (the English game)
M.stats = { lines = 0 }

-- raw cached text -> { lines = { plain strings }, font = id or nil (a code 7), align = "center" / nil (a code 0x53) }
function M.parse(raw)
  local out = { lines = {} }
  if type(raw) ~= "string" then return out end
  if raw:find("\1\7", 1, true) then out.font = M.FONT7 end
  -- xd52m: a cache that keeps code 7's argument writes it as a second control pair "\1" .. char(0xF0 + id) right after
  -- "\1\7" (every "\1." strip removes it; GameUi.codes skips it): the real font then, else FONT7
  local a7 = raw:match("\1\7\1([\240-\247])")
  if a7 then out.font = a7:byte() - 0xF0 end
  if raw:find("\1S", 1, true) then out.align = "center" end
  local s = raw:gsub("\1%z", "\n"):gsub("\1\3", "\n"):gsub("\1.", ""):gsub("[%z\2-\9\11-\31]", "")
  for l in (s .. "\n"):gmatch("(.-)\n") do out.lines[#out.lines + 1] = l end
  if out.lines[#out.lines] == "" and #out.lines > 1 then out.lines[#out.lines] = nil end
  return out
end

function M.has7(raw) return M.ON and type(raw) == "string" and raw:find("\1\7", 1, true) ~= nil end
-- xd52m: a font the cache does not hold (only 0 / 1 are imported) -> the nearest by cell (3 -> 1, 2 / 4 -> 1)
M.NEAR = { [3] = 1, [2] = 1, [4] = 1 }
function M.resolve(ui, font)
  local fonts = ui and ui.g and ui.g.fonts
  if font and fonts and not fonts[font] then return M.NEAR[font] or 0 end
  return font
end
-- xd52m: the font a "\1\7" text asks for (the kept argument, else FONT7); nil without a code 7
function M.font7(raw) if not M.has7(raw) then return nil end return M.parse(raw).font end

-- the line step of a font (cell height + spacing) in game units
function M.lineStep(ui, font)
  local h = ui and ui.g and ui.g:lineHeight(font) or 18
  return h + (M.SPACING[font] or math.floor(h / 3))
end

-- draw raw cached text in a box: x, y = the box's top-left, w / h its size (game units x k), opts: scale (k), color,
-- font (the default font when no code 7), align ("center" / "left"; a code 0x53 centres), vcenter (centre the block in h)
-- -> true when drawn with the disc font
function M.draw(ui, raw, x, y, w, h, opts)
  if not (M.ON and ui and ui.g) then return false end
  opts = opts or {}
  local p = M.parse(raw)
  local font = M.resolve(ui, p.font or opts.font or 0) -- xd52m: resolve
  local k = opts.scale or 1
  local step = M.lineStep(ui, font)
  local cell = ui.g:lineHeight(font)
  local blockH = (#p.lines - 1) * step + cell
  local yy = y
  if opts.vcenter and h then yy = y + (h - blockH * k) / 2 end
  local align = p.align or opts.align or "left"
  for i, l in ipairs(p.lines) do
    local tw = ui.g:textWidth(font, l) * k
    local xx = x
    if align == "center" and w then xx = x + (w - tw) / 2 elseif align == "right" and w then xx = x + w - tw end
    ui.g:text(font, l, xx, yy + (i - 1) * step * k, { scale = k, color = opts.color or { 1, 1, 1, 1 } })
    M.stats.lines = M.stats.lines + 1
  end
  return true
end

return M
