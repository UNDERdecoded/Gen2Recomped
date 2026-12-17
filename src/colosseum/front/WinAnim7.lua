-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE WINDOWS' OPEN / CLOSE ANIMATIONS (front round 7), from start.dol's
-- window code (FORMATS "Front end round 7"):
--
--   * 0x80104E80 makes a window instance (state 0); the runner 0x801028B0
--     moves it to state 1 at once, holds it there while ANY of its
--     animations runs (0x801070F4: the window's own +0x24 or an element's
--     +0x0C without the loop flag +0x46), then state 2 (input); a close
--     request (+0x0A) plays the set's close sound and goes to state 3, held
--     while an animation runs, then 4 (freed, 0x8010474C).
--   * The open / close animations are started by each window's per-frame
--     callback (row +0x14) in its states 0 / 3: 0x801080CC(window, anim) on
--     the window (position + colour of every element) or 0x801081F8(window,
--     element, anim) on single elements. M.WIN lists every window whose
--     callback does that (the call sites below); the others (the title, the
--     top menu, OPTIONS, the summary, the save summary, the YES / NO 0x11,
--     the Battle Mode pages, the PC's own windows 0x93 / 0x9C / ..) open and
--     close with no window animation in the game.
--   * Every element's object gets its SPRITE row's animation when the window
--     opens (0x80104A94 -> 0x80108518; Front1Import v8 `winAnim7.sprite`):
--     the loops (glows, arrows, blinking dots, the NO DATA letters).
--   * The chosen element's cursor object (its second sprite, 0x80104CA0)
--     gets that sprite's animation, restarted when the choice changes (the
--     hand's bob 0x186): M.cursor.
--
-- Run time: GameWindows.drawWindow asks M.wrap (one "-- front r7" line) for
-- the animated objects of windows drawn without their own; a window that
-- stops being drawn plays its close animation over the next frames (the
-- last draw replayed with the same transform: M.endFrame from the host's
-- draw). M.track does the same for screens drawn without drawWindow (the
-- PC, the party's slots, the field message box). COLOFRONT7_OFF=1 or
-- M.on = false: no animations.

local M = {}

M.on = not (os.getenv and os.getenv("COLOFRONT7_OFF") == "1")
M.GHOST_CAP = 240 -- frames: a close that never ends is dropped (log once)

-- window -> { open, close } (the callbacks' 0x801080CC calls)
M.WIN = {
  [0x41] = { 1, 7 }, [0x109] = { 1, 7 },         -- 0x8000D404 / 0x8000D6EC (the field menu; FieldWindows plays them itself)
  [0x63] = { 1, 7 },                             -- 0x8001B094 / 0x8001B130 (the party)
  [0x59] = { 0x5E, 0x62 },                       -- 0x80017A64 / 0x80017C94 (the bag)
  [0x5A] = { 0x66, 0x6A }, [0x5F] = { 0x66, 0x6A }, -- 0x80014FA0 / 0x80014FF8, 0x800196D8 / 0x80019730
  [0x5B] = { 0x6E, 0x72 }, [0x5C] = { 0x6E, 0x72 }, [0x5D] = { 0x6E, 0x72 }, [0x5E] = { 0x6E, 0x72 }, -- 0x80014A98 / 0x80014AC0
  [0x60] = { 0x76, 0x7A },                       -- 0x8002C144 / 0x8002C25C (the mart list)
  [0x61] = { 0x7E, 0x82 },                       -- 0x8002AAB4 / 0x8002AADC (the quantity)
  [0x6E] = { 0x56, 0x5A }, [0x70] = { 0x56, 0x5A }, -- 0x8002815C / 0x800281C8, 0x800285D4 / 0x800285FC (name entry)
  [0x73] = { 0x1C2, 0x1C6 }, [0x74] = { 0x1C2, 0x1C6 }, [0x75] = { 0x1C2, 0x1C6 }, [0x76] = { 0x1C2, 0x1C6 }, -- 0x8004D2C8 .. (the P*DA pages)
  [0x77] = { 0x86, 0x8A },                       -- 0x8004E93C / 0x8004E99C (mail)
  [0x8F] = { 0xFF, 0x103 },                      -- 0x80054520 / 0x80054628 (the PC screen)
  [0x90] = { 0x107, 0x10B }, [0x91] = { 0x107, 0x10B }, [0x92] = { 0x107, 0x10B }, -- 0x80056668 / 0x80056690
  [0x1A] = { 0xBC, 0xC0 }, [0x1B] = { 0xC4, 0xC8 }, -- 0x80038334 / 0x8003835C, 0x8003829C / 0x800382C4
  [0x25] = { 0xB4, 0xB8 }, [0x26] = { 0xB4, 0xB8 }, -- 0x80039FC8 / 0x8003A0E8, 0x8003AC9C / 0x8003ACC4
  [0xE7] = { 0x26, 0x2A },                       -- 0x80012DC4 / 0x80012DEC
  [0x51] = { 0x26, 0x2A }, [0x107] = { 0x26, 0x2A }, -- 0x800136F4 / 0x8001371C (the message boxes at 91, 328)
  -- the message windows' callback 0x80105A3C: 0x26 for window 0x40, else 0x22; 0x2A closes
  [0x0F] = { 0x22, 0x2A }, [0x10] = { 0x22, 0x2A }, [0x40] = { 0x26, 0x2A }, [0x50] = { 0x22, 0x2A },
  [0xE6] = { 0x22, 0x2A }, [0xE8] = { 0x22, 0x2A }, [0xE9] = { 0x22, 0x2A }, [0x10C] = { 0x22, 0x2A },
}
-- the party's slot windows (0x8001AF44: per slot, by the slot's x: > 250 from the right)
M.SLOT = { split = 0xFA, right = { 0x116, 0x11A }, left = { 0x11E, 0x122 } }
-- Battle Mode: the bar 0xBE / the box 0xBC per element (Front1Import v8 tables); before a battle
-- 0x80062948 / 0x80063060 fade windows 0xDF / 0xBA out with 0x1C6 and wait for 0xDF
M.BAR, M.BOX, M.BOX_KIND = 0xBE, 0xBC, 3
M.BATTLE_OUT = 0x1C6

M.frame = 0
M.st = {}
M.stats = { opens = 0, closes = 0, ghosts = 0, sprites = 0, dropped = 0, errors = 0 }

local function GW() return require("src.colosseum.field.GameWindows") end

-- the cache's front-1 document (winAnim7), or nil
function M.tables(W)
  local f = W and W.f
  local ok, d = pcall(function() return require("src.colosseum.front.Front1Import").load(f and f.cache) end)
  return ok and d and d.winAnim7 or nil
end

-- pure: the open / close pair of a window (nil = none in the game)
function M.pair(id) return M.WIN[id] end

-- pure: the slot window's pair by its x
function M.slotPair(x) return (x or 0) > M.SLOT.split and M.SLOT.right or M.SLOT.left end

-- front round 9: EVERY Battle Mode page window animates its elements (round 7 missed it): the windows'
-- per-frame callbacks call 0x80070D84(window, list, n), which in state 0 (open) / 3 (close) gives each
-- element the animation of its kind - the window's own (element, kind) list first, else by the element's
-- place: x < 300 -> kind 3 / 4 / 5 for y < 100 / < 200 / below, else 6 / 7 / 8; an element already running
-- a non-looping animation keeps it. Kinds' (open, close) pairs: 0x80267EA8 + 4 kind (BattleMode9Import).
-- The windows whose callback makes the call (0x8006B908 .. 0x800702F0); 0xBE / 0xBC keep round 7's tables.
M.BM9 = { [0x105] = true, [0xD6] = true, [0xC8] = true, [0xDA] = true, [0xF5] = true, [0xB9] = true, [0xB5] = true,
  [0xB6] = true, [0xC2] = true, [0xC1] = true, [0xC0] = true, [0xBF] = true, [0xB3] = true, [0xCC] = true, [0xED] = true,
  [0xEE] = true, [0xB2] = true, [0xEB] = true, [0xB0] = true, [0xB1] = true, [0xAF] = true, [0xAE] = true, [0xAD] = true,
  [0xAC] = true, [0xA8] = true, [0xAA] = true }
M.bm9On = not (os.getenv and os.getenv("COLOFRONT9_OFF") == "1")

-- pure: the kind 0x80070D84 gives an element at (x, y)
function M.posKind(x, y)
  if (x or 0) < 300 then
    if (y or 0) < 100 then return 3 elseif (y or 0) < 200 then return 4 end
    return 5
  end
  if (y or 0) < 100 then return 6 elseif (y or 0) < 200 then return 7 end
  return 8
end

local function tables9(W)
  local f = W and W.f
  local ok, d = pcall(function() return require("src.colosseum.front.Front1Import").load(f and f.cache) end)
  return ok and d and d.battleMode9 or nil
end
M.tables9 = tables9

-- the element animations of a window's open (k = 1) / close (k = 2) from the tables: { [element] = anim }
function M.elementAnims(W, id, k)
  local t = M.tables(W)
  if not t then return nil end
  local out
  local t9 = M.bm9On and M.BM9[id] and tables9(W)
  if t9 and t9.kinds then
    local list = t9.lists and t9.lists[id] or {}
    for _, el in ipairs(W:elements(id)) do
      local kind = list[el.i] or M.posKind(el.e.x, el.e.y)
      local pr = t9.kinds[kind]
      local a = pr and pr[k]
      if a and a ~= 0 then out = out or {}; out[el.i] = a end
    end
    return out
  end
  if id == M.BAR and t.bar then
    for _, r in ipairs(t.bar) do
      local pr = t.kinds and t.kinds[r[2]]
      if pr and pr[k] and pr[k] ~= 0 then out = out or {}; out[r[1]] = pr[k] end
    end
  elseif id == M.BOX and t.kinds and t.kinds[M.BOX_KIND] then
    local a = t.kinds[M.BOX_KIND][k]
    if a and a ~= 0 then
      out = {}
      for _, el in ipairs(W:elements(id)) do out[el.i] = a end
    end
  end
  return out
end

-- ---- animation players --------------------------------------------------------------------------
local function start(doc, anim, obj)
  local G = GW()
  local p = G.player(doc, anim, obj)
  G.step(p, obj) -- the starter runs the first frame at once (0x801080CC / 0x801081F8)
  return p
end

local function running(p) return p and not (p.done and not (p.mv or p.col or p.sc)) end

-- a player is "blocking" unless its animation set the loop flag (op 11, the object's +0x46)
local function blocking(p, obj) return running(p) and not (obj and obj.flag11) end

local function stepAll(s)
  local G = GW()
  for k, p in pairs(s.players) do
    local obj = k == "win" and s.obj or s.els[k]
    if obj then G.step(p, obj) end
  end
end

local function busy(s)
  for k, p in pairs(s.players) do
    local obj = k == "win" and s.obj or s.els[k]
    if blocking(p, obj) then return true end
  end
  return false
end
M.busyState = busy

-- true while window id's open / close animation runs (the game's states 1 / 3: no input)
function M.busy(id)
  local s = M.st["w" .. tostring(id)]
  return s ~= nil and not s.dead and busy(s)
end

-- ---- the transform of a draw, for replaying it after the screen stopped drawing ----------------------
local function capture()
  local g = love.graphics
  if not (g and g.transformPoint) then return nil end
  if g.getCanvas and g.getCanvas() ~= nil then return nil end
  local x0, y0 = g.transformPoint(0, 0)
  local x1, y1 = g.transformPoint(1, 0)
  local x2, y2 = g.transformPoint(0, 1)
  local sx, sy, sw, sh
  if g.getScissor then sx, sy, sw, sh = g.getScissor() end
  return { a = x1 - x0, b = y1 - y0, c = x2 - x0, d = y2 - y0, tx = x0, ty = y0, sc = sx and { sx, sy, sw, sh } or nil }
end

local function replay(xf, fn)
  local g = love.graphics
  g.push("all")
  g.origin()
  if xf then
    local t = love.math.newTransform()
    t:setMatrix(xf.a, xf.c, 0, xf.tx, xf.b, xf.d, 0, xf.ty, 0, 0, 1, 0, 0, 0, 0, 1)
    g.applyTransform(t)
    if xf.sc then g.setScissor(xf.sc[1], xf.sc[2], xf.sc[3], xf.sc[4]) else g.setScissor() end
  end
  local ok, e = pcall(fn)
  g.pop()
  return ok, e
end

-- draw fn with every pixel's alpha times a (0..1): a canvas, then drawn premultiplied
function M.withAlpha(a, fn)
  if a >= 0.999 then return fn() end
  if a <= 0.001 then return end
  local g = love.graphics
  local cur = g.getCanvas()
  local w, h
  if cur then w, h = cur:getDimensions() else w, h = g.getDimensions() end
  if not (M.cv and M.cv:getWidth() == w and M.cv:getHeight() == h) then
    local okC, c = pcall(g.newCanvas, w, h)
    if not okC then return fn() end
    M.cv = c
  end
  g.push("all")
  g.setCanvas(M.cv)
  g.clear(0, 0, 0, 0)
  local ok, e = pcall(fn)
  g.pop()
  g.push("all")
  g.origin()
  g.setScissor()
  g.setColor(a, a, a, a)
  g.setBlendMode("alpha", "premultiplied")
  g.draw(M.cv, 0, 0)
  g.pop()
  if not ok then error(e, 0) end
end

-- ---- states ---------------------------------------------------------------------------------------
-- spec: { doc, home = {x, y}, open = anim, close = anim, els = { [element] = obj home {x, y} },
--         elOpen = { [element] = anim }, elClose = { [element] = anim }, loops = { [element] = anim } }
local function newState(key, spec)
  local G = GW()
  local hx, hy = spec.home and spec.home[1] or 0, spec.home and spec.home[2] or 0
  local s = { key = key, spec = spec, obj = G.newObj(hx, hy), els = {}, players = {}, born = M.frame, last = M.frame,
    stepped = M.frame }
  if spec.els then for i, h in pairs(spec.els) do s.els[i] = G.newObj(h[1], h[2]) end end
  local doc = spec.doc
  if doc then
    if spec.open then s.players.win = start(doc, spec.open, s.obj) end
    for i, a in pairs(spec.loops or {}) do
      if s.els[i] then s.players[i] = start(doc, a, s.els[i]); M.stats.sprites = M.stats.sprites + 1 end
    end
    for i, a in pairs(spec.elOpen or {}) do
      if s.els[i] then s.players[i] = start(doc, a, s.els[i]) end
    end
  end
  M.stats.opens = M.stats.opens + 1
  return s
end

local function startClose(s)
  local spec, doc = s.spec, s.spec.doc
  local any = false
  if doc and spec.close then s.players.win = start(doc, spec.close, s.obj); any = true end
  if doc then
    for i, a in pairs(spec.elClose or {}) do
      if s.els[i] then s.players[i] = start(doc, a, s.els[i]); any = true end
    end
  end
  s.closing, s.closeAt = true, M.frame
  if any then M.stats.closes = M.stats.closes + 1 end
  return any
end

-- the generic entry: a screen drawn at frame M.frame under key; returns its state (s.obj / s.els animated).
-- ghost(s) redraws it while it closes (nil: no close animation is shown)
function M.track(key, spec, ghost, xform)
  if M.ghosting then return M.ghosting.key == key and M.ghosting or nil end
  local s = M.st[key]
  if s and s.closing and not s.dead then
    -- drawn again while closing: the game makes a new window (a new opening)
    s = nil
  end
  if not s or s.dead or s.last < M.frame - 1 then
    s = newState(key, spec)
    M.st[key] = s
  elseif s.stepped ~= M.frame then
    s.stepped = M.frame
    stepAll(s)
  end
  s.last = M.frame
  s.ghost = ghost
  s.xf = xform and capture() or nil
  s.xform = xform
  return s
end

-- ---- GameWindows.drawWindow's hook ---------------------------------------------------------------------
local function specFor(W, id, o)
  local pr = M.WIN[id]
  local t = M.tables(W)
  local loops
  if t and t.sprite then
    for _, el in ipairs(W:elements(id)) do
      local a = el.e.s and t.sprite[el.e.s]
      if a and not (o and o.els and o.els[el.i]) then loops = loops or {}; loops[el.i] = a end
    end
  end
  local elOpen, elClose = M.elementAnims(W, id, 1), M.elementAnims(W, id, 2)
  if not (pr or loops or elOpen or elClose) then return nil end
  local w = W:window(id)
  local els = {}
  for _, el in ipairs(W:elements(id)) do
    if (loops and loops[el.i]) or (elOpen and elOpen[el.i]) or (elClose and elClose[el.i]) then els[el.i] = { el.e.x, el.e.y } end
  end
  return { doc = W.doc, home = { w.x, w.y }, open = pr and pr[1], close = pr and pr[2], els = els, loops = loops,
    elOpen = elOpen, elClose = elClose }
end
M.specFor = specFor

local function decorate(s, o, own)
  local o2 = {}
  for k, v in pairs(o or {}) do o2[k] = v end
  if s.spec.open or s.spec.close then o2.win = s.obj end
  local els = {}
  if o and o.els then for k, v in pairs(o.els) do els[k] = v end end
  for k, v in pairs(s.els) do if not (own and own[k]) then els[k] = v end end
  o2.els = els
  return o2
end

-- o' for W:drawWindow(ui, id, o): nil = draw o as it is
local function setFollow(v)
  local ok, G = pcall(require, "src.colosseum.field.GameUi")
  if ok and type(G) == "table" then G.follow7 = v end
end
M.setFollow = setFollow

function M.wrap(W, ui, id, o)
  if not M.ghosting then setFollow(nil) end
  if not M.on or M.ghosting or (o and (o.win or o.noAnim7)) then return nil end
  if M.frame <= 0 then return nil end -- no host frame hook (tests, tools)
  local key = "w" .. tostring(id)
  local s = M.st[key]
  local spec = s and not s.dead and not s.closing and s.spec or specFor(W, id, o)
  if not spec then return nil end
  local own = o and o.els
  local cap = { W = W, ui = ui, id = id, o = o }
  s = M.track(key, spec, function(st) return W:drawWindow(ui, id, decorate(st, cap.o, own)) end, true)
  if not s then return nil end
  -- the screen's own text for this window (drawn after it, until the next window) follows it
  if s.spec.open or s.spec.close then
    local dx, dy = M.offset(s)
    local a = s.obj.a / 255
    if dx ~= 0 or dy ~= 0 or a < 1 then setFollow({ dx = dx, dy = dy, a = a }) end
  end
  return decorate(s, o, own)
end

-- text a screen draws for element el of window id follows that element's open / close animation
-- (offset from its home, alpha); returns true when one is set. M.setFollow(nil) ends it.
function M.elFollow(id, el)
  local s = M.st["w" .. tostring(id)]
  local o = s and not s.dead and s.els and s.els[el]
  if not o then setFollow(nil); return false end
  local dx, dy, a = o.x - o.hx, o.y - o.hy, o.a / 255
  if dx == 0 and dy == 0 and a >= 1 then setFollow(nil); return false end
  setFollow({ dx = dx, dy = dy, a = a })
  return true
end

-- ---- the host's frame hooks ------------------------------------------------------------------------------
function M.tick()
  M.frame = M.frame + 1
  if not M.installed then M.installed = true; pcall(M.install) end
end

function M.endFrame()
  if not M.on then return end
  for key, s in pairs(M.st) do
    if not s.dead and s.last < M.frame then
      if not s.closing then
        if not (s.ghost and startClose(s)) then s.dead = true end
      elseif s.stepped ~= M.frame then
        s.stepped = M.frame
        stepAll(s)
      end
      if not s.dead then
        if not busy(s) then s.dead = true
        elseif M.frame - (s.closeAt or M.frame) > M.GHOST_CAP then
          s.dead = true; M.stats.dropped = M.stats.dropped + 1
        else
          M.ghosting = s
          local ok
          if s.xform then ok = replay(s.xf, function() s.ghost(s) end)
          else ok = pcall(s.ghost, s) end
          M.ghosting = nil
          M.stats.ghosts = M.stats.ghosts + 1
          if not ok then s.dead = true; M.stats.errors = M.stats.errors + 1 end
        end
      end
    end
    if s.dead and s.last < M.frame - 2 then M.st[key] = nil end
  end
end

-- front round 9: true while window id is still on screen - drawn on the last frame (its close not started yet) or
-- its close animation running. Battle Mode's pages run modally (0x80071344 -> 0x801026A4: open, input, close until
-- idle, then the next page), so the next page waits for this.
function M.pending(id)
  local s = M.st["w" .. tostring(id)]
  if not s or s.dead then return false end
  if s.closing then return busy(s) end
  return s.last >= M.frame - 1
end

-- ---- screens drawn without drawWindow -----------------------------------------------------------------------
-- the colour of a tracked state's window object as 0..1 alpha
function M.alpha(s) return s and s.obj and s.obj.a / 255 or 1 end
-- its offset from home
function M.offset(s)
  if not (s and s.obj) then return 0, 0 end
  return s.obj.x - s.obj.hx, s.obj.y - s.obj.hy
end

-- the PC screen (window 0x8F, callback 0x800544A8): its opening 0xFF (from 512 above) plays only when the
-- caller set r13 - 0x62DC (0x80054760's second argument: 0x80055B98 passes 1, the box's own entry
-- 0x800558B8 / 0x800552D4 pass 0); its close 0x103 (up 512) always. Pc33Draw calls this every frame after
-- its ui:begin; when the PC stops drawing, 0x8F's elements are replayed sliding up (the box, the hand, the
-- menus and the help line are other windows: gone at once).
function M.pc(W, ui, id, skip)
  if not M.on or M.frame <= 0 or not W then return end
  local pr = M.WIN[id]
  M.track("pc", { doc = W.doc, home = { 0, 0 }, close = pr and pr[2] }, function(st)
    return W:drawWindow(ui, id, { win = st.obj, skip = skip or {} })
  end, true)
end

-- a party slot (Party4): the slot window's slide (0x8001AF44); returns dx, dy for the slot
function M.slot(W, i, x, redraw)
  setFollow(nil)
  if not M.on or M.frame <= 0 then return 0, 0 end
  local pr = M.slotPair(x)
  local s = M.track("slot" .. tostring(i), { doc = W and W.doc, home = { x, 0 }, open = pr[1], close = pr[2] }, redraw, true)
  if not s then return 0, 0 end
  return M.offset(s)
end

-- the hand cursor of window id on element i: its sprite's animation (the bob), restarted when the choice
-- changes (0x80104CA0); returns dx, dy
function M.cursor(W, id, i)
  if not M.on or not W then return 0, 0 end
  local e = W.doc.elements[i]
  local t = M.tables(W)
  local a = e and e.s2 and t and t.sprite and t.sprite[e.s2]
  if not a then return 0, 0 end
  local key = "cur" .. tostring(id)
  local s = M.st[key]
  if not s or s.el ~= i or s.last < M.frame - 1 then
    local G = GW()
    s = { key = key, el = i, obj = G.newObj(0, 0), last = M.frame, stepped = M.frame }
    s.p = start(W.doc, a, s.obj)
    M.st[key] = s
  elseif s.stepped ~= M.frame then
    s.stepped = M.frame
    GW().step(s.p, s.obj)
  end
  s.last = M.frame
  s.spec, s.els, s.players, s.dead = {}, {}, {}, false
  return s.obj.x, s.obj.y
end

-- the cursor object of a chosen element (0x80104CA0): the element's second sprite at the element's point +
-- the sprite row's +5 / +6, the sprite's own size; returns x, y, w, h (window space) or nil
function M.cursorRect(W, e)
  local sp = e and e.s2 and e.s2 > 0 and W and W.doc.sprites[e.s2]
  if not sp then return nil end
  local t = M.tables(W)
  local off = t and t.cursor and t.cursor[e.s2]
  return e.x + (off and off[1] or 0), e.y + (off and off[2] or 0), sp.w, sp.h
end

-- a sprite row's loop (the element objects' animation, 0x80104A94) for screens that draw the element
-- themselves: one shared object per key, stepped once a frame, restarted after a frame without a draw
function M.loopObj(W, key, sprite)
  if not M.on or not W or M.frame <= 0 then return nil end
  local t = M.tables(W)
  local a = sprite and t and t.sprite and t.sprite[sprite]
  if not a then return nil end
  local k = "loop" .. tostring(key)
  local s = M.st[k]
  if not s or s.anim ~= a or s.last < M.frame - 1 then
    local G = GW()
    s = { key = k, anim = a, obj = G.newObj(0, 0), last = M.frame, stepped = M.frame, spec = {}, els = {}, players = {} }
    s.p = start(W.doc, a, s.obj)
    M.st[k] = s
    M.stats.sprites = M.stats.sprites + 1
  elseif s.stepped ~= M.frame then
    s.stepped = M.frame
    GW().step(s.p, s.obj)
  end
  s.last = M.frame
  return s.obj
end

-- the field message box (FieldSkin's E:drawBox): the window 0x107's fade (0x26 in 2 frames / 0x2A out in 5)
function M.install()
  local okE, E = pcall(require, "src.colosseum.field.FieldEvents")
  if okE and type(E) == "table" and E.drawBox and not E._winAnim7 then
    E._winAnim7 = true
    local oBox = E.drawBox
    E.drawBox = function(self, L, ...)
      if not M.on or M.frame <= 0 or M.ghosting then return oBox(self, L, ...) end
      local W = GW().get(self.f)
      local pr = M.WIN[0x107]
      local b = self.box
      local args = { ... }
      local s = M.track("msg", { doc = W and W.doc, home = { 0, 0 }, open = pr[1], close = pr[2] }, function(st)
        local old, had = self.box, self.skinHadBox
        self.box, self.skinHadBox = b, true
        local ok, e = pcall(M.withAlpha, M.alpha(st), function() oBox(self, L, unpack(args)) end)
        self.box, self.skinHadBox = old, had
        if not ok then error(e, 0) end
      end, false)
      self.skinHadBox = true -- the game's box fades; no reconstructed grow
      return M.withAlpha(M.alpha(s), function() oBox(self, L, unpack(args)) end)
    end
  end
end

return M
