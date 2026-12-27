-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, XD-NATIVES-12 (-- xdnat12): THE 0xC1 WINDOW that 40.61 / 40.62 open and close (XdNat7 keeps s.proc61 while
-- it is up and plays sound 0x5B4; before this round the window itself was not drawn). Env XDNAT12C1=0 = before.
-- FROM CODE (start.dol USA) + RAM (Dolphin states, kit xd/nat12 tools/gates12.py; r13 = 0x804EFE20):
--   * Window 0xC1 (cache xd_r21): home (100, 0); element 0x512 part 500 at (0, 107) 68 x 52, element 0x65C part 724 at
--     (24, 115) 36 x 38. Both carry the element callback 0x800666F0, which shows the element (0x8010E6A4 (el, 1)) only
--     when ALL of:
--       1. byte r13-0x7E4F != 0 - set at field start (0x800666D8), cleared at field teardown: the field is running;
--       2. game value [[r13-0x7624]+0x24] != 0 through 0x801A02F0 (0.132's reader). RAM: the pointer is 0x80BBB464 and
--          +0x24 = 0x5AD = 1453 in every state read (m6in, m6pier_end, m2in, m2talk, d19go, b218last), and 1453 = 1 there.
--          S1_out hero_main sets 1453 (0.129) right before its 40.61 -> PORT: XdState.flag(st, 1453);
--       3. the current floor's row (0x80123198: the 0x40-byte floor rows [r13-0x73EC], id at +2) byte +1, through
--          0x801230D0 (kind 2 -> 4 or 1 by the battle state), == 1. RAM: 192 of 286 floors are kind 1 incl. every field
--          room checked (M6_out 0x99, M2_out 0x77, M3_out 0x84, M5_labo_2F 0x8D); kind 2 = M1_water_colo / M2_earth_colo
--          and the battle stages 0x1F4+, 5 / 6 / 7 the 0x384+ floors. The cache keeps the floor rows' +0 (area) but not
--          +1 -> PORT: rec.field.kind when a cache has it (NEXT CACHE: XdFloors keeps +1), else 1 for a field room (the
--          port draws this only over the field, never in a battle).
--     Otherwise the element is hidden (0x8010E6A4 (el, 0)).
--   * Element 0x65C's alpha (0x800667B8, stored at +0x67): t += the frame's seconds (0x8000E910), alpha = int(300 x 0.5 x
--     (1 + cos(2 pi t / 1.5))) clamped to 50..255 (r2-0x7788 2 pi, -0x7784 1.5, -0x777C 1, -0x7778 0.5, -0x7780 300;
--     0x800E63C0 = fdlibm cos). t is a global (r13-0x54D4) that keeps running between opens - RECONSTRUCTED: the port
--     starts it at 0 at each open.
--   * WHAT IT IS: the MIROR RADAR lamp. [r13-0x7624] = 0x804E87FC = MIROR B.'s roaming row (XdMiror35Import), +0x24 its
--     `radar` flag; 40.61 / 40.62 bracket message 16004 "Oh! MIROR B. may have appeared!" (S1_out / M6_out hero_main), and
--     his appear code (0x80295F78 -> 0x80296410 / 0x8029667C) opens it around the same message (XdPost2's say -> openFor).
-- Hook: XdNat9.installEvents' draw (one line, "-- xdnat12"): drawn after the field's events, before the money window.

local M = {}
M.ON = not (os.getenv and os.getenv("XDNAT12C1") == "0")
M.WIN = 0xC1
M.EL = { frame = 0x512, lamp = 0x65C }
M.GATE_VALUE = 0x5AD -- RAM [[r13-0x7624]+0x24]
M.PERIOD, M.AMP, M.LO, M.HI = 1.5, 300, 50, 255
M.stats = { opened = 0, drawn = 0, hidden = 0 }

-- (pure) the lamp element's alpha after t seconds (0x800667B8)
function M.lampAlpha(t)
  local a = math.floor(M.AMP * 0.5 * (1 + math.cos(2 * math.pi * (t or 0) / M.PERIOD)))
  if a > M.HI then a = M.HI end
  if a < M.LO then a = M.LO end
  return a
end

-- (pure) the callback's three gates: running (field up), value (game value 1453), kind (floor row +1)
function M.gates(running, value, kind)
  return running and value ~= nil and value ~= 0 and (kind == nil or kind == 1)
end

-- the gate's id: the MIROR B. row's +0x24 (xd_mirorb35.lua `radar`, caches >= 35), else the RAM value 1453
function M.gateId(f)
  local okP, P2 = pcall(require, "src.xd.XdPost2")
  local cfg = okP and P2 and P2.loadCfg and P2.loadCfg(f)
  return (type(cfg) == "table" and tonumber(cfg.radar)) or M.GATE_VALUE
end

local function gateValue(s)
  local St = require("src.xd.XdState")
  return s and s.state and St.flag(s.state, M.gateId(s.f)) or 0
end

local function clock() return love and love.timer and love.timer.getTime and love.timer.getTime() or os.clock() end

-- xdnat12: MIROR B.'s appear (0x80295F78 -> 0x80296410 / 0x8029667C) opens 0xC1 around message 16004 "Oh! MIROR B. may
-- have appeared!" and closes it after the message (0x80066650). The port's message there is a timed say -> open for `sec`.
function M.openFor(s, sec)
  if s then s.c1until12 = clock() + (sec or 3) end
end

-- (pure) whether the window is up: 40.61 .. 40.62 (s.proc61) or a timed open
function M.isOpen(s, now)
  return s ~= nil and (s.proc61 == true or (s.c1until12 ~= nil and (now or 0) < s.c1until12))
end

local function floorKind(field)
  local fl = field and field.rec and field.rec.field
  return fl and fl.kind or nil -- nil (caches <= v39) = a field floor (kind 1)
end

function M.inst(s, doc)
  if not M.isOpen(s, clock()) then s._c1nat12 = nil; return nil end
  local c = s._c1nat12
  if c then return c end
  local W = require("src.xd.Xd21Win")
  local i = W.open(doc, M.WIN)
  if not i then return nil end
  c = { inst = i, t = 0, last = nil }
  s._c1nat12 = c
  M.stats.opened = M.stats.opened + 1
  return c
end

function M.draw(field, L)
  if not M.ON then return false end
  local s = field and field.scripts
  if not (s and M.isOpen(s, clock())) then if s then s._c1nat12 = nil; s.c1until12 = nil end; return false end
  local W = require("src.xd.Xd21Win")
  local doc = W.doc(field.cache)
  if not doc then return false end
  local okU, ui = pcall(require("src.xd.Xd7Ui").get, field)
  if not (okU and ui and ui.g) then return false end
  local c = M.inst(s, doc)
  if not c then return false end
  local now = clock()
  local dt = c.last and math.max(0, math.min(0.25, now - c.last)) or 0
  c.t = c.t + dt
  c.last = now
  pcall(W.update, c.inst, dt) -- the window row's open animation, if any, and the parts' own
  local show = M.gates(true, gateValue(s), floorKind(field))
  if not show then M.stats.hidden = M.stats.hidden + 1; return false end
  local la = M.lampAlpha(c.t)
  for _, el in ipairs(c.inst.els or {}) do if el.i == M.EL.lamp and el.obj and el.obj.col then el.obj.col[4] = la end end
  ui.g:begin(L)
  local ok = pcall(W.draw, ui.f or field, c.inst, 0, 0, 1, {})
  ui.g:finish()
  love.graphics.setColor(1, 1, 1, 1)
  if ok then M.stats.drawn = M.stats.drawn + 1 end
  return ok
end

function M.hudLine()
  return ("xdnat12: 0xC1 window opened %d drawn %d hidden %d"):format(M.stats.opened, M.stats.drawn, M.stats.hidden)
end

return M
