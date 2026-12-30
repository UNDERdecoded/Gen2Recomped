-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD (-- xdbag2, follow-up to the user's bag bug 2026-12-25): THE BATTLE'S PARTY PAGE IS THE FIELD'S PARTY SCREEN.
-- The POKeMON command (and the pick after a KO) had no page of its own in XD: the command window stayed up with its cursor
-- moved (Battle19's party stage only draws through Colosseum's window table, which XD has none of). Dolphin (kit xd/bag2,
-- wild GLIGAR at a POKe SPOT with a 3-member party poked into the state: dumps pt2 = POKeMON -> member -> SHIFT, pt3 = a KO
-- -> the forced pick -> SEND OUT) shows the game opening the FIELD'S party screen (pocket_menu's panels, faces, HP bars,
-- "Choose a POKeMON." 15041 + CANCEL) over the battle with its windows off; A on a member opens the member window (0x5D's
-- 3-row frame) "Do what with X?" (15042): SHIFT (15013) / SUMMARY (15011) / CANCEL (15006) - SEND OUT (15039) in place of
-- SHIFT on the KO pick; the panels slide in after the windows go (A -> f604: the big panel from the left, the small ones and
-- the prompt from the right, 14 frames) and out the same ways (10 frames) when the choice is made.
-- Ported: the page = Xd11Party with the battle layout (Xd11Party.BATTLE1: one big panel + five small for a single battle),
-- the battle's members (HP, FNT); SHIFT / SEND OUT go to Battle19's own choice (menuKey / koKey, so its rules - fainted, already
-- out, trapped - give their lines, shown in the prompt window); SUMMARY opens the field's summary (Xd38Summary) of that
-- member and B comes back to the member window; B / CANCEL = back to the command window (not on the KO pick).
-- Hooked per battle (XdBattle.new -> M.attach). XDPARTY2=0 = the old (command-window) page.
-- RECONSTRUCTED: the slide timing (measured on the dumps), the KO pick's open delay (as the POKeMON command's), the small
-- panel's FNT spot, a double battle's layout (the field's 2 big + 4 small).

local M = {}
M.ON = os.getenv("XDPARTY2") ~= "0"
-- s (battle clock): A -> the panels start in (pt2 f549 -> f604: 55 frames), in over 14 frames, out over 10 (f902 -> f912);
-- after CANCEL the battle's windows come back 50 frames after the panels leave (pt1 f708 -> f760)
M.HIDE_T, M.SLIDE_T, M.OUT_T, M.BACK_T = 55 / 30, 14 / 30, 10 / 30, 50 / 30
M.TEXT = { prompt = 15041, shift = 15013, sendOut = 15039, summary = 15011, cancel = 15006 }
M.SUB_ROWS = 3
M.stats = { attached = 0, opened = 0, draws = 0, keys = 0, touches = 0, shifts = 0, summaries = 0, notes = 0 }

local A = { ["return"] = true, space = true, z = true, kpenter = true }
local Bk = { escape = true, backspace = true, x = true }

local function now(self) return self.t or 0 end

-- which page is up: "switch" (the POKeMON command) / "ko" (the pick after a KO) / nil
function M.mode(self)
  if not (M.ON and self and self.xd) then return nil end
  if self.phase == "ko19" and self.ko then return "ko" end
  local c = self.phase == "command" and self.cmd
  if c and c.stage == "party" and c.purpose == "switch" then return "switch" end
  return nil
end

local function pm(f, id, fb)
  local ok, v = pcall(function() local X20 = require("src.xd.Xd20Menu"); return X20.label(f, id, nil) end)
  return ok and v or fb
end

-- the members as Xd11Party / Xd38Summary want them (the battle's HP; the save's member for the summary)
function M.members(self)
  local list, src = {}, {}
  for i, m in ipairs(self.b and self.b.sides[1].party or {}) do
    local mem = m.src and m.src.member
    list[i] = { name = m.name, level = m.level, hp = m.hp, max = m.max, species = m.species, gender = m.gender or (mem and mem.gender),
      shadow = m.shadowId and true or nil, purified = mem and mem.purified, pid = mem and mem.pid, member = mem, status = m.status }
    src[i] = mem or list[i]
  end
  return list, src
end

-- the screen's bag-like state (one per battle; its ui survives the member window / the summary)
function M.page(self)
  local pb = self._xdparty2
  if not pb then
    pb = { f = self.f, ui = nil }
    pb.common = function(_, _, fb) return fb end
    self._xdparty2 = pb
  end
  local list = M.members(self)
  pb.party = function() return pb.ui and pb.ui.party20 or list end
  pb.list = list
  return pb
end

local function doubles(self) return #(self.b and self.b.sides[1].active or {}) > 1 end

function M.open(self, mode)
  local pb = M.page(self)
  local sel = 1
  if mode == "ko" then
    sel = self.ko.sel or 1
    local out = self.ko.e and self.ko.e.out -- the cursor starts on the fainted battler (Dolphin pt3 f960), not the rules' pick
    for i, m in ipairs(self.b.sides[1].party) do if out and m == out then sel = i end end
  else
    local c = self.cmd
    for i, m in ipairs(self.b.sides[1].party) do if c and m == c.mon then sel = i end end
  end
  pb.ui = { kind = "party", sel = sel, battle2 = mode, slideT = M.SLIDE_T, promptR = true,
    layout2 = (not doubles(self)) and require("src.xd.Xd11Party").BATTLE1 or nil,
    prompt = pm(self.f, M.TEXT.prompt, "Choose a POKéMON.") }
  pb.t0 = now(self)
  pb.mode = mode
  self._xdparty2Out = nil
  M.stats.opened = M.stats.opened + 1
  return pb
end

local function ready(self, mode)
  local pb = self._xdparty2
  if not (pb and pb.ui and pb.mode == mode and (pb.ui.kind == "party" or pb.ui.kind == "summary")) then pb = M.open(self, mode) end
  return pb
end

local function subRows(self, mode)
  return { pm(self.f, mode == "ko" and M.TEXT.sendOut or M.TEXT.shift, mode == "ko" and "SEND OUT" or "SHIFT"),
    pm(self.f, M.TEXT.summary, "SUMMARY"), pm(self.f, M.TEXT.cancel, "CANCEL") }
end

-- a line from the battle's rules (c.note / ko.note) in the prompt window, two lines at the middle space
function M.split(t)
  t = tostring(t or "")
  if #t <= 18 then return { t } end
  local best, bd = nil, 1e9
  for i = 1, #t do if t:sub(i, i) == " " and math.abs(i - #t / 2) < bd then best, bd = i, math.abs(i - #t / 2) end end
  if not best then return { t } end
  return { t:sub(1, best - 1), t:sub(best + 1) }
end

local function sound(self, what) pcall(self.sound, self, self.WIN and self.WIN.CMD, what) end

-- hand the choice to Battle19 (class keypressed: menuKey / koKey) with the cursor on the member
local function choose(self, pb, mode)
  local u = pb.ui
  local k = u.sel
  M.using = true
  local note
  local ok, err = pcall(function()
    if mode == "ko" then
      self.ko.sel, self.ko.note = k, nil
      M.classKey(self, "return")
      note = self.ko and self.ko.note
    else
      local c = self.cmd
      c.sel, c.note = k, nil
      M.classKey(self, "return")
      note = self.cmd == c and c.stage == "party" and c.note or nil
    end
  end)
  M.using = false
  if not ok then error(err, 0) end
  if note then
    u.sub, u.msg20 = nil, M.split(note)
    M.stats.notes = M.stats.notes + 1
    return true
  end
  M.stats.shifts = M.stats.shifts + 1
  self._xdparty2Out = { t = now(self), back = false }
  pb.mode = nil -- the next POKeMON command / KO pick opens (and slides in) afresh
  return true
end

local function cancel(self, pb, mode)
  if mode == "ko" then sound(self, "cancel"); return true end -- the KO pick can't be left
  sound(self, "cancel")
  local c = self.cmd
  c.stage, c.sel, c.note = "cmd", 3, nil
  self._xdparty2Out = { t = now(self), back = true }
  pb.mode = nil
  return true
end

-- keys while the page is up; true = used
function M.key(self, key)
  if M.using then return nil end
  local out = self._xdparty2Out
  if M.ON and self.xd and out and now(self) - out.t < M.OUT_T + (out.back and M.BACK_T or 0) and self.phase == "command" then return true end -- the windows are still coming back
  local mode = M.mode(self)
  if not mode then return nil end
  local pb = ready(self, mode)
  M.stats.keys = M.stats.keys + 1
  if now(self) - (pb.t0 or 0) < M.HIDE_T + M.SLIDE_T then return true end -- no input while the panels come in
  local u = pb.ui
  if u.kind == "summary" then
    pcall(require("src.xd.Xd38Summary").key, pb, key)
    return true
  end
  local up, down = key == "up" or key == "w", key == "down" or key == "s"
  local left, right = key == "left" or key == "a", key == "right" or key == "d"
  local n = #pb.list
  if u.msg20 then u.msg20 = nil; return true end -- the rule's line goes with the next key (that key does nothing else)
  if u.sub then
    if up or down then u.sub.sel = (u.sub.sel - 1 + (down and 1 or -1)) % M.SUB_ROWS + 1; sound(self, "move")
    elseif Bk[key] then u.sub = nil; sound(self, "cancel")
    elseif A[key] then
      if u.sub.sel == 1 then sound(self, "decide"); return choose(self, pb, mode)
      elseif u.sub.sel == 2 then
        sound(self, "decide")
        local _, src = M.members(self)
        u.sub = nil
        pb.ui = { kind = "summary", mon = u.sel, back = u, party20 = src, canSwitch38 = false }
        M.stats.summaries = M.stats.summaries + 1
      else u.sub = nil; sound(self, "cancel") end
    end
    return true
  end
  -- the list: members 1..n, then CANCEL (n + 1)
  local big = u.layout2 and #u.layout2.big or 2
  if up or down then u.sel = (u.sel - 1 + (down and 1 or -1)) % (n + 1) + 1; sound(self, "move")
  elseif right and u.sel <= big and n > big then u.sel = big + 1; sound(self, "move")
  elseif left and u.sel > big and u.sel <= n then u.sel = 1; sound(self, "move")
  elseif Bk[key] or (A[key] and u.sel > n) then return cancel(self, pb, mode)
  elseif A[key] then u.sub = { sel = 1, rows2 = subRows(self, mode) }; sound(self, "decide") end
  return true
end

-- touch: a panel = pick (again = A), CANCEL, the member window's rows, outside the window = B
function M.touch(self, x, y)
  if M.using then return nil end
  local mode = M.mode(self)
  if not mode then return nil end
  local pb = ready(self, mode)
  M.stats.touches = M.stats.touches + 1
  local L = self.f and self.f.layout and self.f:layout()
  if not L then return M.key(self, "return") end
  local u = pb.ui
  if u.kind == "summary" then
    local okT, used = pcall(require("src.xd.Xd38Summary").touch, pb, L, x, y)
    if okT and used then return true end
    return M.key(self, "escape")
  end
  if u.msg20 then return M.key(self, "return") end
  local s = math.min(L.view.w / 640, L.view.h / 480)
  local ox, oy = L.view.x + (L.view.w - 640 * s) / 2, L.view.y + (L.view.h - 480 * s) / 2
  if u.sub then
    local E = require("src.xd.Xd20Menu").EL.ITEM
    for k = 1, M.SUB_ROWS do
      local rx, ry = ox + E.row[1] * s, oy + (E.row[2] + (k - 1) * E.pitch) * s
      if x >= rx and x < rx + E.row[3] * s and y >= ry and y < ry + E.row[4] * s then u.sub.sel = k; return M.key(self, "return") end
    end
    return M.key(self, "escape")
  end
  local R = require("src.xd.Xd11Party").rects(pb, L)
  for _, row in ipairs(R.rows or {}) do
    if x >= row.x and y >= row.y and x < row.x + row.w and y < row.y + row.h then
      if u.sel == row.i then return M.key(self, "return") end
      u.sel = row.i
      return true
    end
  end
  return true
end

-- XdBattleHud: true = the page drew (or holds the screen); the battle's windows stay off
function M.draw(me, L)
  if not (M.ON and me and me.xd) then return false end
  local t = now(me)
  local mode = M.mode(me)
  local ui = require("src.xd.Xd7Ui").get(me.f)
  if not mode then
    local out = me._xdparty2Out
    local pb = me._xdparty2
    if out and pb and pb.ui and t - out.t < M.OUT_T + (out.back and M.BACK_T or 0) then
      local k = (t - out.t) / M.OUT_T
      if k < 1 and ui and pb.ui.kind == "party" then
        local u = pb.ui
        local m = pb.list and pb.list[u.sel]
        if u.sub and m and not out.back then u.prompt = { "Do what with", tostring(m.name or "?") .. "?" } end -- the member window goes at once, its question stays while the panels leave (Dolphin pt2 f902 .. f912; this ui is dropped: the next page opens afresh)
        u.sub, u.slideK = nil, k * k
        pcall(require("src.xd.Xd11Party").draw, ui, pb, L, 0)
        u.slideK = nil
        love.graphics.setColor(1, 1, 1, 1)
      end
      return out.back and true or k < 1 -- a choice: the battle's line comes on as the panels go
    end
    me._xdparty2Out = nil
    return false
  end
  if not ui then return false end
  local pb = ready(me, mode)
  local age = t - (pb.t0 or t)
  if age < M.HIDE_T then return true end -- the windows off, the panels not in yet
  M.stats.draws = M.stats.draws + 1
  local ok, drawn
  if pb.ui.kind == "summary" then
    ok, drawn = pcall(require("src.xd.Xd38Summary").draw, ui, pb, L)
    local bu = pb.ui
    if bu.kind == "party" and bu.sub and not bu.sub.rows2 then bu.sub.sel, bu.sub.rows2 = 2, subRows(me, mode) end -- B: back to the member window (Xd38Summary.finishClose re-opens it) with the battle's rows, on SUMMARY
  else
    pb.list = M.members(me)
    ok, drawn = pcall(require("src.xd.Xd11Party").draw, ui, pb, L, age - M.HIDE_T)
  end
  love.graphics.setColor(1, 1, 1, 1)
  if not ok then M.stats.err = tostring(drawn) return false end
  return true
end

-- per battle: the instance's keypressed / touchpressed go to the page while it is up
function M.attach(self)
  if not self or self._xdparty2Attached then return end
  self._xdparty2Attached = true
  M.stats.attached = M.stats.attached + 1
  local BA = getmetatable(self) and getmetatable(self).__index
  M.classKey = M.classKey or function(me, key) return BA.keypressed(me, key) end
  local oKey = rawget(self, "keypressed")
  self.keypressed = function(me, key, ...)
    local r = M.key(me, key)
    if r ~= nil then return r end
    if oKey then return oKey(me, key, ...) end
    return BA.keypressed(me, key, ...)
  end
  local oTouch = rawget(self, "touchpressed")
  self.touchpressed = function(me, id, x, y, ...)
    if type(x) == "number" and type(y) == "number" then
      local r = M.touch(me, x, y)
      if r ~= nil then return r end
    end
    if oTouch then return oTouch(me, id, x, y, ...) end
    return BA.touchpressed(me, id, x, y, ...)
  end
end

return M
