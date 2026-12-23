-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 24 (XD-MENUS): THE BATTLE'S COMMAND AND MOVE WINDOWS FROM THEIR OWN ELEMENTS (start.dol).
--
-- Read (kit xd24m; FORMATS "Round 24 (XD-MENUS)"):
--   * COMMANDS = window 0x3A (group 5, sound set 6): the frame (parts 0xC8 .. 0xCB of texture 0x17BE, 16 .. 422 x
--     365 .. 437), the name tab (0xC4 / 0xC5, y 323), four capsules 0xC3 (kind 2, N 7: 38 / 214, 373 / 401,
--     185 x 28) shown only on the cursor's row (callback 0x8001CAC8: element 0x12B / 0x12D / 0x12F / 0x131 hidden
--     unless the window's cursor (+0x9E + +0x9C, 0x8010EC8C) is 0 / 1 / 2 / 3), the cursor rows 0x12C / 0x12E /
--     0x130 / 0x132 (part 0xC2: the red chevron), the labels 0x133 FIGHT (63, 378) / 0x135 ITEM (240, 378) /
--     0x134 POKeMON (63, 406) / 0x136 CALL (240, 406) relabelled by the battle kind (Xd21Battle), and the tab's
--     text 0x137 (48, 334): message 0x42C3 with code 0x36 = the POKeMON's name, drawn at (0, -2) from the element
--     (0x80108464).
--   * MOVES = window 0x39: the same frame widened by a right panel (0xC8 at 414 .. 592, the joint 0xC6 / 0xC7 at
--     390), the same tab and capsules (callback 0x8001C868), the move names in 0x117 (63, 378) / 0x119 (240, 378) /
--     0x118 (63, 406) / 0x11A (240, 406), "PP" 20468 at (409, 378) with the value right-aligned in its 190-wide
--     element (0x8001C530), "Move Type" 20469 at (409, 406), the type picture in 0x11E (526, 406, 72 x 18,
--     0x8001C758), the 0x7C marks (37 x 13) above / below the names (callback 0x8001CA24, not read: hidden here).
-- RECONSTRUCTED: the labels' fonts (0 for the commands, PP and Move Type; 1 for the move names, as the Dolphin frame
-- kit xd12 c2 measures), text at the element's y - 2 (as the tab's 0x80108464 (.., 0, -2)).

local M = {}
M.ON = true
M.CMD, M.MOVES = 0x3A, 0x39
M.CMD_LABELS = { 0x133, 0x135, 0x134, 0x136 }       -- cursor 0 .. 3 = top left, top right, bottom left, bottom right
M.MOVE_LABELS = { 0x117, 0x119, 0x118, 0x11A }
M.TAB = { [0x3A] = 0x137, [0x39] = 0x11D }
M.CAPSULE_CB = { [0x3A] = 0x8001CAC8, [0x39] = 0x8001C868 }
M.PP_EL, M.TYPE_LABEL_EL, M.TYPE_EL = 0x11B, 0x11C, 0x11E
M.MARK_PART = 0x7C
M.TEXT_DY = -2
M.MOVE_FIT = 140 -- the widest move name drawn (a name longer than this shrinks; the 0x117.. elements are 152 wide)
M.stats = { cmd = 0, moves = 0 }
-- xd20 (r25 menus): THE MOVE NAMES' FACE, MEASURED (Dolphin kit xd12 c2, four names): the game fills 0x117.. with
-- message 0x4277 (the move set into code 0x37 by 0x80155144; 0x8001C868 -> 0x80108464) - a narrow, tall face the
-- port's two imported fonts do not have (fonts 0 / 1 both put EARTHQUAKE at 146 / 148; Dolphin draws it 107 wide and
-- 11 tall where font 1's capitals are 9.6). nil NAME_FACE = round 24's font 1 at its own size.
M.NAME_FACE = { font = 1, sx = 0.74, sy = 1.18, dx = 3, dy = -2 }
function M.face(f) return f or { font = 1, sx = 1, sy = 1, dx = 0, dy = 0 } end

-- (pure) the horizontal scale a label of width tw draws with inside fitW (nil: no fit) -- xd20 (r25 menus)
function M.fitScale(tw, fitW)
  if fitW and tw and tw > fitW and tw > 0 then return fitW / tw end
  return 1
end
-- (pure) the drawn width / x scale of a move name of font width tw in the face, fitted to fitW -- xd20 (r25 menus)
function M.nameScale(tw, face, fitW)
  face = M.face(face)
  local sx = face.sx * M.fitScale(tw * face.sx, fitW)
  return tw * sx, sx, face.sy
end
-- (pure) which label element a 1-based item index uses, and the cursor index (0-based) of an item
function M.labelEl(win, i) return (win == M.MOVES and M.MOVE_LABELS or M.CMD_LABELS)[i] end
function M.cursorOf(i) return (i or 1) - 1 end
-- (pure) is the element shown with the cursor on item `sel` (the capsule rows: only the cursor's)
-- xd20 (r27 menus): the 0x7C marks = the "NEW" tag (part 0x7C's picture) of a Shadow POKeMON's moves (0x8001CA24 ->
-- 0x8001E294 -> 0x8014B234): element 0x10B / 0x10D / 0x10C / 0x10E = move slot 0 / 1 / 2 / 3; slot 0 never; a slot
-- whose move is 0 or a Shadow move (0x164 .. 0x176) never; else shown while bit (slot - 1) of the Shadow record's
-- (byte 1 >> 2) & 7 is CLEAR. What sets those bits is not read; the port keeps them in m.markBits[slot] (nil = clear).
M.MARK_SLOT = { [0x10B] = 0, [0x10D] = 1, [0x10C] = 2, [0x10E] = 3 }
function M.markShown(elId, mon)
  local k = M.MARK_SLOT[elId]
  if not (k and k > 0 and mon and mon.shadowId and not mon.purified) then return false end
  local mv = mon.moves and mon.moves[k + 1]
  local id = mv and (type(mv) == "table" and mv.id or mv) or 0
  if id == 0 or (id >= 0x164 and id < 0x177) then return false end
  return not (mon.markBits and mon.markBits[k])
end
function M.shown(win, el, sel, capsules, mon)
  local e = el.e
  if e.part == 0xC3 and e.cb == M.CAPSULE_CB[win] then
    local k = 0
    for j, c in ipairs(capsules or {}) do if c == el.i then k = j end end
    return k == sel
  end
  if e.part == M.MARK_PART then return M.markShown(el.i, mon) end -- xd20 (r27 menus)
  return true
end

local function inst(me, win)
  me._xd24win = me._xd24win or {}
  local W = require("src.xd.Xd21Win")
  local f = me.f
  local doc = f and W.doc(f.cache)
  if not doc then return nil end
  local i = me._xd24win[win]
  if not i then i = W.open(doc, win, { anim = false }); me._xd24win[win] = i end
  return i, doc, W
end

-- draw: me = the battle HUD's object, c = its command state, helpers = { typeIcon(typ, x, y, s), moveName(id), labels, moveType(id) }
function M.draw(me, c, ox, oy, s, helpers)
  if not M.ON then return false end
  helpers = helpers or {}
  local moves = c.stage == "move" or c.stage == "target"
  local win = moves and M.MOVES or M.CMD
  local I, doc, W = inst(me, win)
  if not I then return false end
  local okU, ui = pcall(require("src.xd.Xd7Ui").get, me.f)
  if not (okU and ui) then return false end
  local gu = require("src.xd.Xd24Msg").fontUi(ui)
  if not gu then return false end
  local sel = (c.stage == "target" and c.move) or c.sel or 1
  W.setCursor(I, M.cursorOf(sel) + 1)
  W.clock(I, love.timer.getTime())
  local capsules = {}
  for _, el in ipairs(I.els) do if el.e.part == 0xC3 and el.e.cb == M.CAPSULE_CB[win] then capsules[#capsules + 1] = el.i end end
  local labelOf = {}
  local items = moves and (c.mon and c.mon.moves or {}) or (helpers.labels or {})
  for i = 1, 4 do local id = M.labelEl(win, i); if id then labelOf[id] = i end end
  local it = moves and items[sel] or nil
  local function txt(font, t, x, y, a, align, w, fitW, sx0, sy0)
    if not t or t == "" then return end
    local tw = gu:textWidth(font, t)
    local k = (sx0 or 1) * M.fitScale(tw * (sx0 or 1), fitW) -- the move names: the measured face, then fitted to the name's element (MOVE_FIT)
    local ky = sy0 or 1
    M.stats.fit = M.stats.fit or {}; M.stats.fit[t] = { tw, k, ky } -- xd20 (r25 menus): the last width / scales per drawn label (films, tests)
    local xx = x
    if align == "right" and w then xx = x + w - tw * k end
    if k == 1 and ky == 1 then gu:text(font, t, ox + xx * s, oy + (y + M.TEXT_DY) * s, { scale = s, color = { 1, 1, 1, a } })
    else -- xd20 (r25 menus): a narrow / tall FACE (scaled about the text's top left), not a smaller font
      local g = love.graphics
      g.push(); g.translate(ox + xx * s, oy + (y + M.TEXT_DY) * s); g.scale(k, ky)
      gu:text(font, t, 0, 0, { scale = s, color = { 1, 1, 1, a } })
      g.pop()
    end
  end
  local t0 = love.timer.getTime()
  W.draw(me.f, I, ox, oy, s, {
    show = function(el) return M.shown(win, el, sel, capsules, c.mon) end, -- xd20 (r27 menus): + the POKeMON (the 0x7C marks)
    other = function(el, x, y, w, h, a)
      if el.e.part == 0xC3 then W.drawCapsule(me.f, doc, el.e.part, x, y, w, a * 255, true, t0, ox, oy, s) end
    end,
    text = function(el, x, y, w, h, a)
      local id = el.e.text
      if id == 20468 then
        txt(0, require("src.xd.Xd20Menu").label(me.f, id, "PP"), x, y, a)
        if it then txt(0, ("%d/ %d"):format(it.pp or 0, it.max or it.pp or 0), x, y, a, "right", w) end
      elseif id == 20469 then txt(0, require("src.xd.Xd20Menu").label(me.f, id, "Move Type"), x, y, a) end
    end,
  })
  -- the elements without a text id: the labels, the tab, the type picture
  for _, el in ipairs(I.els) do
    local e = el.e
    local x, y = I.obj.x + el.obj.x, I.obj.y + el.obj.y
    local i = labelOf[el.i]
    if i then
      if moves then
        local mv = items[i]
        local F = M.face(M.NAME_FACE) -- xd20 (r25 menus): the measured face (nil = round 24's font 1 at y + 2)
        if mv then txt(F.font, helpers.moveName and helpers.moveName(mv.id) or "?", x + F.dx, y + F.dy - M.TEXT_DY, 1, nil, nil, M.MOVE_FIT, F.sx, F.sy) end
      else txt(0, items[i], x, y, 1) end
    elseif el.i == M.TAB[win] then
      txt(0, c.mon and c.mon.name or "", x, y, 1)
    elseif moves and el.i == M.TYPE_EL and it and helpers.typeIcon and helpers.moveType then
      love.graphics.setColor(1, 1, 1, 1)
      pcall(helpers.typeIcon, helpers.moveType(it.id), ox + x * s, oy + y * s, s)
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  if moves then M.stats.moves = M.stats.moves + 1 else M.stats.cmd = M.stats.cmd + 1 end
  M.stats.last = { win = win, sel = sel }
  return true
end

return M
