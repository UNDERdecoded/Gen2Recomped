-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE DOUBLE-BATTLE TARGET PICKER (front round 8), as start.dol does it
-- (FORMATS "Front end round 8"):
--
--   * the move choice 0x80264D58: the move window (0x800117BC, window 0x4C)
--     returns a move; 0x8022B2CC(user, move, .., picker 0x8026503C, 1, 0, -1)
--     switches on the move's TARGET byte (row +0x03, jump table 0x8039A2F4):
--     only kind 0 (one chosen POKeMON) asks, and only while at least two
--     OTHER battlers stand (0x801F2654 mode 0: every living battler but the
--     user, foes AND the partner); kinds 1 / 4 / 6 / 7 take the foe across,
--     2 / 5 the user, 3 a random foe - no picker;
--   * the picker 0x8026503C fills three entries - the foe across (accessor
--     0x0F), the other foe (0x10), the PARTNER (0x0E) - each with its HP
--     box's window (0x801F76B8 kind 3; 0 when that battler is down) and runs
--     0x80011288: window 0xFF's four arrows (elements 0x1258 / 0x1259 /
--     0x125A / 0x125B = sprite 947, menu003's arrow, beside the HP boxes 0x47 /
--     0x48 / 0x46 / 0x45) are made choosable only for the entries' boxes
--     (0x8005D8F8: element flag 0x80); the cursor starts on 0x125A (the box
--     0x46), else 0x125B, else the first; the window runner moves it with the
--     default mover 0x80102F38 (window row byte 1 = 0x24: input mode 1, no
--     wrap - front/Cursor6); the element callback 0x8000E204 shows ONLY the
--     chosen arrow; sprite 947's loop (animation 56, front/WinAnim7) slides
--     it; B returns -1 (back to the move window), A the entry;
--   * while it runs the move window stays up, DIMMED: 0x800117BC ends with
--     0x801080CC(window, 0x20) (colour 0x808080FF at once) and starts again
--     with 0x1E (white) when the picker is cancelled; no camera move, no name
--     text (the HP boxes carry the names);
--   * the ball's picker 0x80264ADC (a ball from the bag, 0x80264488) is the
--     same window with the two foes only.
--
-- Battle mode 0x10 (battle row kind 16: none on the disc) uses window 0x104
-- (button pictures) and the move window 0xF7 with an INFO page: not ported.
-- COLOFRONT8_OFF=1 or M.on = false: the round-18 pointer.

local M = {}

M.on = not (os.getenv and os.getenv("COLOFRONT8_OFF") == "1")
M.WIN = 0xFF
M.EL = { [0x47] = 4696, [0x48] = 4697, [0x46] = 4698, [0x45] = 4699 } -- 0x1258..0x125B (0x80011288's switch)
M.FIRST = { 0x46, 0x45 } -- 0x80102138(0xFF, 0x125A) then 0x125B
M.DIM, M.LIT = 0x20, 0x1E -- the move window's colour animations around the picker
M.ONE = 0 -- the move row's target kind that asks
M.MSG_NO_AURA, M.MSG_NOT_SHADOW, M.FLAG_SEEN, M.REFUSE_WAIT = 0x7716, 0x7702, 0x99F, 0x40 -- the ball picker's refusal
M.stats = { opened = 0, moved = 0, picked = 0, cancelled = 0, ball = 0, touch = 0, ally = 0 }

local A = { ["return"] = true, space = true, z = true, kpenter = true }
local B = { escape = true, backspace = true, x = true }

local function R() return require("src.colosseum.battle.BattleRules") end

-- the HP box window of a battler in play
function M.boxOf(self, m)
  for k = 1, 2 do
    local s = self.b and self.b.sides[k]
    for i, x in ipairs(s and s.active or {}) do
      if x == m then return self.WIN and self.WIN.HP and self.WIN.HP[k] and self.WIN.HP[k][i] end
    end
  end
  return nil
end

-- pure: the living battlers other than the user (0x801F2654 mode 0)
function M.others(b, user, alive)
  alive = alive or R().alive
  local out = {}
  for k = 1, 2 do
    for _, m in ipairs(b.sides[k].active) do if m ~= user and alive(m) then out[#out + 1] = m end end
  end
  return out
end

-- pure: does a move with this target kind ask (kind 0, at least two others)?
function M.asks(kind, nOthers) return (kind or 0) == M.ONE and (nOthers or 0) >= 2 end

-- the entries in the game's order: the foes (side 2's slots), then the partner (foes only for a ball)
function M.entries(self, user, foesOnly)
  local alive = R().alive
  local out = {}
  for _, m in ipairs(self.b.sides[2].active) do
    if alive(m) then out[#out + 1] = { mon = m, box = M.boxOf(self, m) } end
  end
  if not foesOnly then
    for _, m in ipairs(self.b.sides[1].active) do
      if m ~= user and alive(m) then out[#out + 1] = { mon = m, box = M.boxOf(self, m), ally = true } end
    end
  end
  for _, e in ipairs(out) do e.el = e.box and M.EL[e.box] end
  return out
end

-- pure: the choosable arrows in window order (elements 0x1258..0x125B) -> { { el, x, y, entry }, .. }
function M.rects(doc, entries)
  local byEl = {}
  for _, e in ipairs(entries) do if e.el then byEl[e.el] = e end end
  local out = {}
  for _, el in ipairs({ 4696, 4697, 4698, 4699 }) do
    local e = byEl[el]
    local d = doc and doc.elements and doc.elements[el]
    if e then out[#out + 1] = { el = el, x = d and d.x or 0, y = d and d.y or 0, entry = e } end
  end
  return out
end

-- pure: the first choice (0x125A, else 0x125B, else the first choosable)
function M.first(rects)
  for _, box in ipairs(M.FIRST) do
    for i, r in ipairs(rects) do if r.el == M.EL[box] then return i end end
  end
  return 1
end

local function mode(W)
  local C = require("src.colosseum.front.Cursor6")
  return C.mode(W and W:window(M.WIN))
end

-- open the picker on command c: kind "move" (the move's targets) or "ball" (the foes)
function M.open(self, c, kind, user)
  local W = require("src.colosseum.field.GameWindows").get(self.f)
  local ents = M.entries(self, user, kind == "ball")
  local rects = M.rects(W and W.doc, ents)
  c.t8 = { kind = kind, rects = rects, sel = M.first(rects), wrap = mode(W) == 2 }
  M.stats.opened = M.stats.opened + 1
  return c.t8
end

function M.chosen(c)
  local t = c and c.t8
  local r = t and t.rects[t.sel]
  return r and r.entry
end

-- a direction: the default mover over the choosable arrows
function M.move(self, c, dx, dy)
  local t = c.t8
  local C = require("src.colosseum.front.Cursor6")
  local s = C.move(t.rects, t.sel, dx, dy, t.wrap)
  if s ~= t.sel then t.sel = s; M.stats.moved = M.stats.moved + 1; self:sound(M.WIN, "move") end
  -- the ball picker keeps Battle19's index (c.foes[c.sel]) in step
  if t.kind == "ball" and c.foes then
    local e = M.chosen(c)
    for i, m in ipairs(c.foes) do if e and m == e.mon then c.sel = i end end
  end
end

local function dir(key)
  if key == "up" or key == "w" then return 0, -1 end
  if key == "down" or key == "s" then return 0, 1 end
  if key == "left" or key == "a" then return -1, 0 end
  if key == "right" or key == "d" then return 1, 0 end
  return nil
end

-- the move's A on the move window in a double battle (BattleApp's own rule otherwise): true = handled
function M.moveA(self, c)
  local slot = c.mon and c.mon.moves[c.sel]
  if not slot or slot.pp <= 0 then return false end
  local mv = self.d.battle.moves[slot.id] or {}
  local others = M.others(self.b, c.mon)
  if not M.asks(mv.target, #others) then return false end
  self:sound(self.WIN.MOVES, "decide")
  c.stage, c.move = "target", c.sel
  M.open(self, c, "move", c.mon)
  return true
end

function M.key(self, key)
  local c = self.cmd
  if not (M.on and self.phase == "command" and c) then return nil end
  -- the move window in a double battle: the game's rule for asking (partner included)
  if c.stage == "move" and A[key] and #self.b.sides[1].active + #self.b.sides[2].active > 2 then
    if M.moveA(self, c) then return true end
    return nil
  end
  if c.stage == "target" then
    if not c.t8 then M.open(self, c, "move", c.mon) end
    local dx, dy = dir(key)
    if dx then M.move(self, c, dx, dy); return true end
    if A[key] then
      local e = M.chosen(c)
      if not e then return true end
      self:sound(M.WIN, "decide")
      M.stats.picked = M.stats.picked + 1
      if e.ally then M.stats.ally = M.stats.ally + 1 end
      self.choices[#self.choices + 1] = { mon = c.mon, move = c.move, target = e.mon }
      c.t8 = nil
      self:nextChooser()
      return true -- story59: nextChooser returns nil - the same A fell through to BattleApp and chose FIGHT for the next POKeMON
    elseif B[key] then
      self:sound(M.WIN, "cancel")
      M.stats.cancelled = M.stats.cancelled + 1
      c.stage, c.sel, c.t8 = "move", c.move, nil
      return true
    end
    return true
  end
  if c.stage == "btarget" then
    if not c.t8 then M.open(self, c, "ball", c.mon); M.stats.ball = M.stats.ball + 1; M.move(self, c, 0, 0) end
    if c.t8.refuse then return true end -- the refusal's message is up (no input until it closes)
    local dx, dy = dir(key)
    if dx then M.move(self, c, dx, dy); return true end
    if B[key] then c.t8 = nil end
    if A[key] then
      -- 0x80264ADC: a POKeMON without the Shadow field (0xC2, 0x8011FC74) is refused in the picker itself:
      -- message 0x7716 (flag 0x99F clear) or 0x7702, wait 0x40 frames (0x801F000C), close, pick again
      local e = M.chosen(c)
      if e and not e.mon.shadowId then
        local okF, set = pcall(function() local fl = self.f.scripts and self.f.scripts.flags or self.f.flags; return fl and fl:test(M.FLAG_SEEN) end)
        local id = (okF and set) and M.MSG_NOT_SHADOW or M.MSG_NO_AURA
        local okP, B19 = pcall(require, "src.colosseum.battle.Battle19")
        local partner = okP and B19.partnerName and B19.partnerName(self) or nil
        c.t8.refuse = { text = self:line(id, { [0x2C] = partner }), t = 0, id = id }
        M.stats.refused = (M.stats.refused or 0) + 1
        return true
      end
    end
    return nil -- A / B: Battle19's ball rule
  end
  return nil
end

-- a tap: on a choosable target's HP box (or its arrow) = choose it (a second tap = A); elsewhere = A
function M.touch(self, x, y)
  local c = self.cmd
  if not (M.on and self.phase == "command" and c and c.t8 and (c.stage == "target" or c.stage == "btarget")) then return nil end
  local ui = require("src.colosseum.field.GameUi").get(self.f)
  local W = require("src.colosseum.field.GameWindows").get(self.f)
  if not (ui and W and x and y) then return nil end
  local mx, my = (x - (ui.ox or 0)) / (ui.s or 1), (y - (ui.oy or 0)) / (ui.s or 1)
  local tapX = mx
  for i, r in ipairs(c.t8.rects) do
    local hit = false
    mx = tapX - M.shift(W, ui, r.entry.box) -- arrowwide1
    local bx = r.entry.box and W.bounds and W:bounds(r.entry.box)
    if bx and mx >= bx.x and mx < bx.x + bx.w and my >= bx.y and my < bx.y + bx.h then hit = true end
    if not hit and mx >= r.x - 34 and mx < r.x + 34 and my >= r.y - 4 and my < r.y + 36 then hit = true end
    if hit then
      M.stats.touch = M.stats.touch + 1
      if c.t8.sel == i then return self:keypressed("return") end
      c.t8.sel = i
      M.move(self, c, 0, 0)
      self:sound(M.WIN, "move")
      return true
    end
  end
  return self:keypressed("return")
end

-- arrowwide1 (user: "the select pokemon ui arrow doesn't move with the Pokemon's ui in widescreen"): HUD LAYOUT = WIDESCREEN moves the HP
-- boxes to the screen's edges (render/gfx/GfxHud10); the arrow beside a box goes with it
function M.shift(W, ui, box)
  local H = package.loaded["src.colosseum.render.gfx.GfxHud10"]
  return H and H.boxShift and H.boxShift(W, ui, box) or 0
end

-- window 0xFF: only the chosen arrow (0x8000E204)
function M.drawArrow(self, W, ui, c)
  local t = c.t8
  local r = t and t.rects[t.sel]
  if not r then return end
  local skip = {}
  for _, el in ipairs({ 4696, 4697, 4698, 4699 }) do if el ~= r.el then skip[el] = true end end
  local dx = M.shift(W, ui, r.entry.box)
  love.graphics.push(); love.graphics.translate(dx, 0)
  local ok, err = pcall(W.drawWindow, W, ui, M.WIN, { skip = skip })
  love.graphics.pop()
  if not ok then error(err, 0) end
end

-- THE MOVE WINDOW's info box (element callbacks of window 0x4C): the PP element 194 (0x80010294) draws
-- message 0x197 ("/") and the two numbers (message 0xD2), but "--" (message 0x2BE1) for SHADOW RUSH (move
-- 0x164) and "??" (0x2B6D) for "????" (0x165); the TYPE element 195 (0x8001047C) draws a PICTURE, not a
-- name: the move's type row's sprite (the type table 0x8035B500 +0x02 = front/TypePic6), none for SHADOW
-- RUSH, sprite 0x5D (the ??? type's) for "????".
M.SHADOW_RUSH, M.UNKNOWN = 0x164, 0x165
M.PP_TEXT = { [0x164] = "--", [0x165] = "??" }
M.UNKNOWN_PIC = 0x5D

-- pure: what the info box shows for a move id: ppText (nil = the numbers), the type picture rule
function M.info(moveId)
  if moveId == M.SHADOW_RUSH or moveId == 0 then return { pp = M.PP_TEXT[0x164], pic = "none" } end
  if moveId == M.UNKNOWN then return { pp = M.PP_TEXT[0x165], pic = M.UNKNOWN_PIC } end
  return { pic = "type" }
end

-- draw the move window (inner = the round-18 drawer) with the game's info box; dim = the picker's colour
-- (animation 0x20 on the window: 0x808080FF at once), its texts and pictures too
function M.drawMoves(self, W, ui, L, inner, dim)
  local GW = require("src.colosseum.field.GameWindows")
  local win = W:window(self.WIN.MOVES)
  local obj
  local k = 1
  if dim then
    obj = GW.newObj(win and win.x or 0, win and win.y or 0)
    local p = GW.player(W.doc, M.DIM, obj)
    for _ = 1, 4 do GW.step(p, obj) end
    k = obj.r / 255
  end
  local c = self.cmd
  local cur = c and c.mon and c.mon.moves[c.sel]
  local inf = M.info(cur and cur.id or 0)
  local pe, te = W.doc.elements[(self.MOVE_EL and self.MOVE_EL.pp) or 194], W.doc.elements[195]
  local oDrawW, oText = W.drawWindow, ui.text
  local ownW, ownT = rawget(W, "drawWindow"), rawget(ui, "text")
  local types = self.d.b18 and self.d.b18.types
  W.drawWindow = function(w2, ui2, id, o)
    if dim and id == self.WIN.MOVES then
      o = o or {}
      o.win = obj
      M.stats.dimmed = (M.stats.dimmed or 0) + 1
    end
    return oDrawW(w2, ui2, id, o)
  end
  ui.text = function(u, f, s, x, y, o)
    o = o or {}
    -- the PP numbers: the Shadow moves' dashes / question marks
    if pe and inf.pp and x == pe.x and y == pe.y - 2 and type(s) == "string" and s:match("^%d+/%d+$") then
      s = inf.pp .. "/" .. inf.pp
    end
    if dim then
      local cc = o.color or { 1, 1, 1, 1 }
      o.color = { cc[1] * k, cc[2] * k, cc[3] * k, cc[4] or 1 }
    end
    return oText(u, f, s, x, y, o)
  end
  if self.d.b18 then self.d.b18.types = {} end -- the type's NAME is not what the game draws
  local ok, err = pcall(inner)
  if self.d.b18 then self.d.b18.types = types end
  rawset(W, "drawWindow", ownW) -- back to what the instances had (normally the class methods)
  rawset(ui, "text", ownT)
  if not ok then error(err, 0) end
  -- the type picture into element 195
  if cur and te and inf.pic ~= "none" then
    local s
    if inf.pic == "type" then
      local mv = self.d.battle.moves[cur.id]
      s = mv and require("src.colosseum.front.TypePic6").sprite(self.f, mv.type)
    else s = inf.pic end
    local tex, sp
    if s then tex, sp = W:sprite(s) end
    if tex and sp then
      love.graphics.setColor(k, k, k, 1)
      ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, (win and win.x or 0) + te.x, (win and win.y or 0) + te.y, sp.w, sp.h)
      love.graphics.setColor(1, 1, 1, 1)
      M.stats.typePics = (M.stats.typePics or 0) + 1
    else
      M.stats.typePicMissing = (M.stats.typePicMissing or 0) + 1
    end
  end
end

function M.install()
  if M.installed then return end
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  local okM, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if not (okA and okM) then return end
  M.installed = true
  R().allyTargets = true -- a one-POKeMON move may hit the partner (Gen 3; BattleRules.targets "-- front r8")
  local oKey, oCmd, oTouch = BA.keypressed, BA.commandWindows, BA.touchpressed
  function BA:keypressed(key, ...)
    local r = M.key(self, key)
    if r ~= nil then return r end
    return oKey(self, key, ...)
  end
  function BA:touchpressed(id, x, y, ...)
    local r = M.touch(self, x, y)
    if r ~= nil then return r end
    return oTouch(self, id, x, y, ...)
  end
  function BA:commandWindows(W, ui, L, ...)
    local c = self.cmd
    if not (M.on and c) then return oCmd(self, W, ui, L, ...) end
    if c.stage == "move" then return M.drawMoves(self, W, ui, L, function() oCmd(self, W, ui, L) end, false) end
    if not (c.stage == "target" or c.stage == "btarget") then return oCmd(self, W, ui, L, ...) end
    if c.stage == "target" then
      if not c.t8 then M.open(self, c, "move", c.mon) end
      -- the move window as the game leaves it (the chosen move lit), dimmed; then the arrow
      local sel = c.sel
      c.stage, c.sel = "move", c.move
      local ok, err = pcall(M.drawMoves, self, W, ui, L, function() oCmd(self, W, ui, L) end, true)
      c.stage, c.sel = "target", sel
      if not ok then error(err, 0) end
    else
      -- the bag is closed once a ball is chosen (0x80264488 -> 0x80264ADC): only the arrow over the battle
      if not c.t8 then M.open(self, c, "ball", c.mon); M.move(self, c, 0, 0) end
      local rf = c.t8.refuse
      if rf then
        -- the refusal: the line typed out, then 0x40 frames, then the picker again
        rf.t = rf.t + 1 / 60
        local BAc = getmetatable(self) and getmetatable(self).__index or {}
        local speed = self.TYPE_SPEED or BAc.TYPE_SPEED or 40
        local keep = self.msg
        self.msg = { text = rf.text, t = rf.t, full = rf.t * speed >= #rf.text }
        pcall(self.messageBox, self, W, ui)
        self.msg = keep
        if rf.t * speed >= #rf.text then rf.after = (rf.after or 0) + 1 end
        if (rf.after or 0) >= M.REFUSE_WAIT then c.t8.refuse = nil end
        return
      end
    end
    M.drawArrow(self, W, ui, c)
  end
end

return M
