-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLE MODE RESULTS CARD (front round 11): window 0xBA in MODE 1 after
-- every Battle Mode / BATTLE NOW battle (scene 0x397's main: the battle
-- 0x80069A60, then 0x80062948 -> 0x80061028(1) -> 0x80061F6C(data, 1)), then
-- the challenge flow (0x80063060: BattleMode5:battleDone). FORMATS "Front end
-- round 11".
--
-- FROM THE GAME'S CODE (start.dol):
--   * set-up 0x80061F6C mode 1: the same slot order / slides as the pre-battle
--     card (0x8005FFE4, 0x80062334), every box's countdown 0 (open: the face
--     shows from the start), per side and data slot the HP bar's start = the
--     member's max HP (0x8011F15C), its target = the HP left (0x8011F188), its
--     rate base = the max HP (an empty slot 0 / 0 / 100); the song is sound
--     row 0x1E (not the round's); the two result pictures' scale starts at 2.0,
--     target 1.0 (+0x358 .. +0x364);
--   * the frame callback 0x8005DFC8, mode 1: 2 the slides (as mode 0) -> 4 the
--     HP bars fall: hp -= max x dt x 0.5 down to the target (half the bar per
--     second) until every bar of the four sides is there -> 5 hold 1.3 s -> 6
--     the result pictures: s += clamp(2 x (1 - s) x dt, -2, 2), snapped within
--     one step; when |s - 1| <= 0.01 -> 7 hold 6.0 s -> 8 -> 9 done (no close
--     animation in mode 1). A / B end the card from state 7 on (0x8005E690);
--   * the HP bar elements (0x80061A2C, mode 1 only, the layout's boxes): the
--     bar frame sprite 788 at the element + the slot's slide, then the fill
--     0x80061240: from (3, 4) to (3 + f x (w - 3), h - 4), f = hp / max, colour
--     (0x05, 0xB3, 0x11) above half, (0xC1, 0xBD, 0x16) at <= 0.5, (0xA7, 0x23,
--     0x13) at <= 0.2, the top edge 2 darker (a vertical blend);
--   * the fainted box (0x80061BBC: element sprite 745 over the face) from state
--     5 on for a member whose HP target is 0;
--   * the result pictures (0x80060D70): by the battle's result (0x801EF634:
--     2 / 5 = side 0 won -> side 0 picture 0 (WIN, sprite 743), side 1 picture 1
--     (LOSE, 744); 3 / 4 the other way; else both 2 (DRAW, 852: elements 4140 /
--     4141)), shown from state 6 on with the scale (about the element's centre,
--     0x80108580) and alpha 255 x (1 - (s - 1));
--   * names, trainer pictures, title and round line as the pre-battle card.
-- RECONSTRUCTED: the fade in from the battle (0.5 s from black) and out to the
-- pages (0.5 s); the parties' order is the battle's party order.
-- COLOFRONT11_RES_OFF=1 (or Res11.on = false): no results card.

local R = {}

R.on = not (os.getenv and os.getenv("COLOFRONT11_RES_OFF") == "1")
R.SONG = 0x1E
R.HP_RATE = 0.5      -- r2 - 0x7738
R.HOLD = 1.3         -- r2 - 0x7734
R.SCALE_FROM, R.SCALE_STEP, R.SCALE_CAP = 2.0, 2.0, 2.0 -- r2 - 0x7730 / - 0x772C
R.SCALE_DONE = 0.01  -- r2 - 0x7728
R.WAIT = 6.0         -- r2 - 0x7724
R.BAR_SPRITE = 788   -- 0x80061A2C: li r6, 0x314
R.FAINT_SPRITE = 745
R.FILL = { x = 3, y = 4, green = { 0x05, 0xB3, 0x11 }, yellow = { 0xC1, 0xBD, 0x16 }, red = { 0xA7, 0x23, 0x13 }, half = 0.5, low = 0.2 }
-- result picture elements: id -> { side, kind } (0x8005E7F0 -> 0x80060D70(el, side, kind))
R.PIC = { [3540] = { 0, 0 }, [3541] = { 0, 1 }, [3542] = { 1, 0 }, [3543] = { 1, 1 }, [4140] = { 1, 2 }, [4141] = { 1, 2 } }
R.FADE = 0.5
R.FPS = 60
R.stats = { shown = 0, done = 0, skipped = 0, errors = 0, lastError = nil, lastKinds = nil }

local function clamp(v, a, b) return math.max(a, math.min(b, v)) end

-- ---- pure parts ----------------------------------------------------------------------------------
-- the result pictures by the port's battle result (0x80060D70's table)
function R.kinds(result)
  if result == "won" then return { [0] = 0, [1] = 1 } end
  if result == "lost" then return { [0] = 1, [1] = 0 } end
  return { [0] = 2, [1] = 2 }
end

-- one bar step (state 4): returns true when it reached its target
function R.hpStep(bar, dt)
  if bar.hp == bar.to then return true end
  bar.hp = bar.hp - bar.max * dt * R.HP_RATE
  if bar.hp <= bar.to then bar.hp = bar.to end
  return bar.hp == bar.to
end

-- one scale step (state 6)
function R.scaleStep(s, dt)
  if s.v == s.to then return end
  local step = clamp(R.SCALE_STEP * (s.to - s.v) * dt, -R.SCALE_CAP, R.SCALE_CAP)
  s.v = s.v + step
  if math.abs(s.to - s.v) <= math.abs(step) then s.v = s.to end
end

-- the fill colour by the HP fraction (0x80061240)
function R.colour(f)
  if f <= R.FILL.low then return R.FILL.red end
  if f <= R.FILL.half then return R.FILL.yellow end
  return R.FILL.green
end

-- the bar / fainted-box elements: face element + 6 / + 9 in each group of three (the window's rows)
function R.groups(V)
  local bars, boxes = {}, {}
  for set, sides in pairs(V.FACE) do
    for side, ids in pairs(sides) do
      for j, id in ipairs(ids) do
        bars[id + 6] = { set = set, side = side, j = j - 1 }
        boxes[id + 9] = { set = set, side = side, j = j - 1 }
      end
    end
  end
  return bars, boxes
end

-- ---- the card ------------------------------------------------------------------------------------
local function party(b, k)
  local ok, p = pcall(function() return b.b.sides[k].party end)
  return ok and type(p) == "table" and p or nil
end

-- BattleMode5:battleDone's first line: true = the results card runs first (battleDone is called again after it)
function R.begin(bm, result, b)
  if bm._res11go then bm._res11go = nil; return false end
  if not R.on then return false end
  local V = require("src.colosseum.front.Vs10")
  local fdoc = bm.fe and bm.fe.doc
  local vs = fdoc and fdoc.vs10
  if not (V.on and vs and vs.f and vs.f.hold and bm.W and bm.W:window(V.WIN)) then R.stats.skipped = R.stats.skipped + 1; return false end
  local okS, sides = pcall(V.sides, bm)
  if not (okS and sides) then R.stats.errors = R.stats.errors + 1; R.stats.lastError = tostring(sides); return false end
  local cfg = bm.cfg
  local style = cfg.style == 1 and 1 or 0
  local n = V.nums(vs)
  local c = { mode = cfg.mode or 0, round = cfg.round or 0, colo = cfg.colo or 0, style = style, sides = sides, n = n,
    state = "slide", t = 0, acc = 0, kind = {}, ktime = {}, alpha = 1, res = { result = result, b = b, bars = {}, kinds = R.kinds(result),
    scale = { [0] = { v = R.SCALE_FROM, to = 1 }, [1] = { v = R.SCALE_FROM, to = 1 } } } }
  if c.mode == 1 then c.colo = 6 end
  for side = 0, 1 do
    local p = party(b, side + 1)
    if p then sides[side].team = p end
    local cnt = #(sides[side].team or {})
    sides[side].count = cnt
    sides[side].set = V.layout(style, cnt)
    sides[side].order = V.order(vs, style, cnt)
    sides[side].pic = V.picture(fdoc, side, sides[side].model)
    c.kind[side], c.ktime[side], c.res.bars[side] = {}, {}, {}
    for j = 0, 5 do
      c.kind[side][j], c.ktime[side][j] = 0, 0 -- mode 1: every box open (0x80062334)
      local m = sides[side].team[j + 1]
      local mx = m and (tonumber(m.max) or (m.stats and m.stats.hp)) or nil
      if m and mx and mx > 0 then
        c.res.bars[side][j] = { hp = mx, to = clamp(tonumber(m.hp) or 0, 0, mx), max = mx, mon = true }
      else
        c.res.bars[side][j] = { hp = 0, to = 0, max = 100 }
      end
    end
  end
  c.slides = V.slides(n, { [0] = sides[0].order, [1] = sides[1].order })
  R.stats.lastKinds = c.res.kinds
  bm.battle = nil
  bm.vs10 = c
  local fe = bm.fe
  pcall(function() for _, s in pairs(require("src.colosseum.front.WinAnim7").st or {}) do s.dead = true end end)
  c.bg = V.scene(fe)
  if c.bg then fe:setClip(c.bg, 1, true) end
  fe:musicStop()
  fe:music(R.SONG)
  fe:fadeKind(2, R.FADE)
  R.stats.shown = R.stats.shown + 1
  return true
end

local function finish(bm)
  local c = bm.vs10
  if not c or c.res.finished then return end
  c.res.finished = true
  R.stats.done = R.stats.done + 1
  bm.vs10 = nil
  bm._res11go = true
  bm.fe:fadeKind(2, R.FADE)
  bm:battleDone(c.res.result, c.res.b)
end

local function frame(bm, c)
  local dt = 1 / R.FPS
  local V = require("src.colosseum.front.Vs10")
  local n = c.n
  if c.bg then pcall(bm.fe.stepScene, bm.fe, c.bg, 1) end
  c.camT = (c.camT or 0) + 1
  local r = c.res
  if c.state == "slide" then
    for side = 0, 1 do
      for j = 0, 5 do V.slide(c.slides.boxes[side][j], dt, n) end
      V.slide(c.slides.panels[side], dt, n)
    end
    V.slide(c.slides.bands[0], dt, n)
    V.slide(c.slides.bands[1], dt, n)
    if V.settled(c.slides) then c.state = "hp" end
  elseif c.state == "hp" then
    local all = true
    for side = 0, 1 do for j = 0, 5 do if not R.hpStep(r.bars[side][j], dt) then all = false end end end
    if all then c.state, c.hold = "hold", 0 end
  elseif c.state == "hold" then
    c.hold = c.hold + dt
    if c.hold >= R.HOLD then c.state = "scale" end
  elseif c.state == "scale" then
    R.scaleStep(r.scale[0], dt)
    R.scaleStep(r.scale[1], dt)
    if math.abs(r.scale[0].v - r.scale[0].to) <= R.SCALE_DONE then c.state, c.hold = "wait", 0 end
  elseif c.state == "wait" then
    c.hold = c.hold + dt
    if c.hold >= R.WAIT then c.state = "out"; bm.fe:fadeKind(3, R.FADE) end
  end
end

function R.update(bm, dt)
  local c = bm.vs10
  if not (c and c.res) then return false end
  if c.state == "out" then
    if bm.fe:fadeDone() then finish(bm) end
    return true
  end
  c.acc = c.acc + math.min(dt or 0, 0.1)
  local k = 0
  while c.acc >= 1 / R.FPS and k < 6 and bm.vs10 == c and c.state ~= "out" do
    c.acc = c.acc - 1 / R.FPS
    k = k + 1
    frame(bm, c)
  end
  return true
end

-- A / B from state 7 on (0x8005E690 mode 1)
function R.action(bm, a)
  local c = bm.vs10
  if not (c and c.res) then return false end
  if (a == "a" or a == "b" or a == "start") and c.state == "wait" then c.state = "out"; bm.fe:fadeKind(3, R.FADE) end
  return true
end

-- the mode-1 elements inside Vs10.draw's loop: true = drawn / hidden here
local BARS, BOXES
function R.element(bm, c, W, ui, el, a)
  local i, e = el.i, el.e
  local V = require("src.colosseum.front.Vs10")
  if not BARS then BARS, BOXES = R.groups(V) end
  local g = love.graphics
  local pic = R.PIC[i]
  if pic then
    local st = c.state
    if not (st == "scale" or st == "wait" or st == "out") then return true end
    if c.res.kinds[pic[1]] ~= pic[2] then return true end
    local s = c.res.scale[pic[1]].v
    local al = clamp(1 - (s - 1), 0, 1) * a
    local tex, sp = W:sprite(e.s)
    if tex and sp then
      local cx, cy = e.x + e.w / 2, e.y + e.h / 2
      g.push(); g.translate(cx, cy); g.scale(s, s); g.translate(-cx, -cy)
      g.setColor(1, 1, 1, al)
      ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, e.x, e.y, e.w, e.h)
      g.pop()
    end
    return true
  end
  local bar, box = BARS[i], BOXES[i]
  local grp = bar or box
  if not grp then return false end
  local sd = c.sides[grp.side]
  if not sd or sd.set ~= grp.set then return true end
  local dsl = sd.order[grp.j]
  local b = c.res.bars[grp.side][dsl]
  if not (b and b.mon) then return true end
  local x = e.x + math.floor(c.slides.boxes[grp.side][dsl].x)
  if bar then
    local tex, sp = W:sprite(R.BAR_SPRITE)
    if tex and sp then g.setColor(1, 1, 1, a); ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, x, e.y, e.w, e.h) end
    local f = b.max > 0 and b.hp / b.max or 0
    if f > 0 then
      local col = R.colour(f)
      local x0, y0 = x + R.FILL.x, e.y + R.FILL.y
      local x1, y1 = x0 + f * (e.w - R.FILL.x), e.y + e.h - R.FILL.y
      g.setColor(col[1] / 255, col[2] / 255, col[3] / 255, a)
      g.rectangle("fill", x0, y0, x1 - x0, y1 - y0) -- inside ui:begin's 640 x 480 transform
    end
  elseif box then
    local st = c.state
    if (st == "hold" or st == "scale" or st == "wait" or st == "out") and b.to == 0 then
      local tex, sp = W:sprite(e.s > 0 and e.s or R.FAINT_SPRITE)
      if tex and sp then g.setColor(1, 1, 1, a); ui:drawRect(tex, sp.x, sp.y, sp.w, sp.h, x, e.y, e.w, e.h) end
    end
  end
  return true
end

return R
