-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 21 (XD-MENUS): THE WINDOW SYSTEM AT RUN TIME. The tables come from the
-- player's start.dol through the import (Xd21MenuImport, data/generated/xd_r21.lua); this file
-- is the game's code ported:
--
--   * THE ANIMATION RUNNER (start.dol 0x8010C6C4), one call per game frame (60 a second; the
--     game runs at most two per drawn frame): first the running tweens advance - position
--     (+0x08 mode: 1 linear i / n, 2 (i * i / n) / n, 3 sqrt(i) / sqrt(n); values truncated
--     like fctiwz), colour (four bytes, linear), scale (floats, linear) - then, unless a WAIT is
--     counting down (it eats the frame), commands run until one stops the list:
--       0 end   1 wait n   2 the object's flag bit 1 (a ~= 0)   3 move   9 move home
--       4 / 5 nothing   6 scale to a / 100, b / 100   7 colour to a (RGBA)   8 picture part a
--       10 loop to row a (n times; flag 0x80 = for ever)   11 the +0x3A flag (a ~= 0)
--     A move's target: home (9), the object's place + (a, b) (flag 0x80) or (a, b); flag 0x08 /
--     0x10 keep x / y; the ease from (flag >> 5) & 3 (0 / 3 linear, 1 (t)^2, 2 sqrt t).
--     A count of 0 sets the end value at once.
--   * WINDOWS draw their element chain in order (0x8010D1A0): each element at the window's
--     place + its own, its picture part's UV from the part's texture (inset by one texel when
--     the element is drawn at another size), negative sizes mirrored, colour = the element's
--     (alpha = element +0x02 x part +0x05 / 255) x the window's / 255. A text element (no
--     part, a text id) is handed to the caller's text function.
--   * OPEN / CLOSE: the window's own animations (the li r4 before bl 0x8010D0E4 in its
--     callbacks: START 1 / 7 = from x 600 in 20 frames, sqrt ease / back out; YES / NO 0x24 /
--     0x17B = fade in 10 / out 7; SAVE 0x17F / 0x185 = from x -320 in 15 / back), and each
--     element's part animation (part +0x00 low 12 bits) when it is created.
-- love.* only in the drawing functions; the runner is pure.

local W = {}
W.FPS = 60
W.MAX_TICKS = 2 -- 0x8010C6C4: r29 = the frames gone by, at most 2

-- ---- the tables ------------------------------------------------------------------------------------
function W.doc(cache)
  if type(cache) ~= "table" then return nil end
  if cache._xd21 ~= nil then return cache._xd21 or nil end
  local d = require("src.xd.Xd21MenuImport").load(cache)
  cache._xd21 = d or false
  return d
end
function W.window(doc, id) return doc and doc.windows and doc.windows[id] end
-- the element chain of a window: { {i = index, e = row}, ... }
function W.chain(doc, id)
  local w = W.window(doc, id)
  if not w then return nil end
  local E = doc.els and doc.els[w.g]
  if not E then return nil end
  local out, k = {}, w.el
  for _ = 1, 256 do
    local e = E[k]
    if not e then break end
    out[#out + 1] = { i = k, e = e }
    if e.f % 128 >= 64 or e.next == 0 or e.next == k then break end
    k = e.next
  end
  return out
end

-- ---- the runner (0x8010C6C4) -------------------------------------------------------------------------
-- an object the runner moves: x, y (s16), col {r, g, b, a} 0..255, sx, sy, flags, f3a, part
function W.obj(x, y, alpha)
  return { x = x or 0, y = y or 0, col = { 255, 255, 255, alpha or 255 }, sx = 1, sy = 1, flags = 0, f3a = false }
end
function W.start(st, anims, id)
  st = st or {}
  st.anims, st.base, st.pc, st.wait = anims, nil, 0, 0
  st.mv, st.cv, st.sv, st.loop = 0, 0, 0, nil
  if id and id ~= 0 and anims and anims[id] then st.base = id end
  return st
end
function W.running(st) return st and (st.base ~= nil or st.mv ~= 0 or st.cv ~= 0 or st.sv ~= 0) end
local function trunc(v) return v >= 0 and math.floor(v) or -math.floor(-v) end
local function ease(mode, i, n)
  if mode == 2 then return (i * i / n) / n end
  if mode == 3 then return math.sqrt(i) / math.sqrt(n) end
  return i / n
end
W.ease = ease

-- one game frame for one object; home = { x, y }
function W.tick(st, o, home)
  if not st then return end
  -- the tweens
  if st.mv ~= 0 then
    st.mi = st.mi + 1
    local t = ease(st.mv, st.mi, st.mn)
    o.x = trunc(t * (st.tx - st.x0) + st.x0)
    o.y = trunc(t * (st.ty - st.y0) + st.y0)
    if st.mi >= st.mn then st.mv = 0 end
  end
  if st.cv ~= 0 then
    st.ci = st.ci + 1
    local t = st.ci / st.cn
    for k = 1, 4 do o.col[k] = trunc(t * (st.c1[k] - st.c0[k]) + st.c0[k]) % 256 end
    if st.ci >= st.cn then st.cv = 0 end
  end
  if st.sv ~= 0 then
    st.si = st.si + 1
    local t = st.si / st.sn
    o.sx = t * (st.s1x - st.s0x) + st.s0x
    o.sy = t * (st.s1y - st.s0y) + st.s0y
    if st.si >= st.sn then st.sv = 0 end
  end
  if not st.base then return end
  for _ = 1, 64 do
    if st.wait > 0 then st.wait = st.wait - 1; return end
    local c = st.anims[st.base + st.pc]
    if not c then st.base, st.pc = nil, 0; return end
    local f, op, n, a, b = c[1], c[2], c[3], c[4], c[5]
    local stop, jump = false, false
    if op == 0 then st.base, st.pc = nil, 0; stop = true
    elseif op == 1 then st.wait = n
    elseif op == 2 then if a ~= 0 then o.flags = o.flags - o.flags % 4 + 2 + o.flags % 2 else o.flags = o.flags - (math.floor(o.flags / 2) % 2) * 2 end
    elseif op == 3 or op == 9 then
      local tx, ty
      if op == 9 then tx, ty = home and home[1] or 0, home and home[2] or 0
      elseif math.floor(f / 128) % 2 == 1 then tx, ty = o.x + a, o.y + b
      else tx, ty = a, b end
      if math.floor(f / 8) % 2 == 1 then tx = o.x end
      if math.floor(f / 16) % 2 == 1 then ty = o.y end
      st.tx, st.ty = trunc(tx), trunc(ty)
      st.mn = n
      if n == 0 then o.x, o.y = st.tx, st.ty; st.mv = 0
      else
        st.x0, st.y0, st.mi = o.x, o.y, 0
        local m = math.floor(f / 32) % 4
        st.mv = (m == 1 and 2) or (m == 2 and 3) or 1
      end
    elseif op == 6 then
      st.s0x, st.s0y, st.s1x, st.s1y, st.sn, st.si = o.sx, o.sy, a / 100, b / 100, n, 0
      if n == 0 then o.sx, o.sy, st.sv = st.s1x, st.s1y, 0 else st.sv = 1 end
    elseif op == 7 then
      local v = a % 0x100000000
      st.c0 = { o.col[1], o.col[2], o.col[3], o.col[4] }
      st.c1 = { math.floor(v / 0x1000000), math.floor(v / 0x10000) % 256, math.floor(v / 0x100) % 256, v % 256 }
      st.cn, st.ci = n, 0
      if n == 0 then o.col = { st.c1[1], st.c1[2], st.c1[3], st.c1[4] }; st.cv = 0 else st.cv = 1 end
    elseif op == 8 then o.part = a
    elseif op == 10 then
      if not st.loop then st.loop = n end
      if math.floor(f / 128) % 2 == 0 then st.loop = st.loop - 1 end
      if st.loop < 0 then st.loop = nil
      else st.pc = a; jump = true end
    elseif op == 11 then o.f3a = a ~= 0 end
    if stop then return end
    if not jump then st.pc = st.pc + 1 end
  end
end

-- ---- a window instance ---------------------------------------------------------------------------------
-- W.open(doc, id) -> inst; opts.anim overrides the open animation (false = none)
function W.open(doc, id, opts)
  opts = opts or {}
  local w = W.window(doc, id)
  local chain = opts.chain or W.chain(doc, id) -- xd20 (r22 menus): opts.chain = a chain built from the window's (Xd22Start: START + OPTIONS)
  if not (w and chain) then return nil end
  local inst = { doc = doc, id = id, w = w, obj = W.obj(w.x, w.y), home = { w.x, w.y }, els = {}, acc = 0, ticks = 0 }
  local openId = opts.anim
  if openId == nil then openId = w.open end
  inst.st = W.start(nil, doc.anims, openId or nil)
  for k, c in ipairs(chain) do
    local e = c.e
    local p = e.part ~= 0 and doc.parts[e.part] or nil
    local alpha = e.alpha or 255
    if p then alpha = math.floor(alpha * (p.alpha or 255) / 255) end
    local o = W.obj(e.x, e.y, alpha)
    o.part = e.part
    inst.els[k] = { i = c.i, e = e, obj = o, home = { e.x, e.y }, st = W.start(nil, doc.anims, p and p.anim ~= 0 and p.anim or nil) }
  end
  W.tickAll(inst) -- the creation frame runs its first commands (an instant move to the start spot)
  return inst
end
function W.tickAll(inst)
  W.tick(inst.st, inst.obj, inst.home)
  for _, el in ipairs(inst.els) do W.tick(el.st, el.obj, el.home) end
  for _, c in ipairs(inst.csr or {}) do W.tick(c.st, c.obj, c.home) end
  inst.ticks = inst.ticks + 1
end
-- start the close animation (opts.anim overrides); W.done(inst) once it has run
function W.close(inst, anim)
  if not inst or inst.closing then return end
  inst.closing = true
  local id = anim
  if id == nil then id = inst.w.close end
  W.start(inst.st, inst.doc.anims, id or nil)
  W.tick(inst.st, inst.obj, inst.home)
end
function W.done(inst) return not inst or (inst.closing and not W.running(inst.st)) end
function W.busy(inst) return inst and W.running(inst.st) end
-- advance by dt seconds (game frames at 60 a second, at most MAX_TICKS per call)
function W.update(inst, dt)
  if not inst then return end
  inst.acc = inst.acc + (dt or 0) * W.FPS
  local n = 0
  while inst.acc >= 1 and n < W.MAX_TICKS do W.tickAll(inst); inst.acc = inst.acc - 1; n = n + 1 end
  if inst.acc > 1 then inst.acc = 1 end
end
-- time an instance by the clock (draw-driven screens)
function W.clock(inst, now)
  if not inst then return end
  if inst.t then W.update(inst, now - inst.t) end
  inst.t = now
end

-- ---- the cursor (0x80115DE8): the window's cursor rows (element flag 0x80), the k-th one = the cursor
-- index (window +0x9E); its +0x0E part chain (part +0x44 while the part's flag 0x80 is clear), each
-- part at the row + the part's (dx, dy) at the part's own size; the chain's later parts replay 0x141
-- (from -8 px, transparent, in 5 frames) each time the cursor lands; every part starts its own animation.
W.CURSOR_ANIM = 0x141
function W.cursorRows(inst)
  local rows = {}
  for _, el in ipairs(inst.els) do if el.e.f >= 128 and el.e.csr and el.e.csr ~= 0 then rows[#rows + 1] = el end end
  return rows
end
function W.setCursor(inst, k)
  if not inst or inst.csrK == k then return end
  inst.csrK = k
  inst.csr = {}
  local row = W.cursorRows(inst)[k]
  if not row then return end
  local doc = inst.doc
  local pid, n = row.e.csr, 0
  while pid and pid ~= 0 and n < 8 do
    local p = doc.parts[pid]
    if not p then break end
    local x, y = row.e.x + (p.dx or 0), row.e.y + (p.dy or 0)
    local o = W.obj(x, y, p.alpha or 255)
    o.part = pid
    local c = { part = pid, obj = o, home = { x, y }, w = p.w, h = p.h, st = W.start(nil, doc.anims, p.anim ~= 0 and p.anim or nil) }
    W.tick(c.st, c.obj, c.home)
    if n > 0 then W.start(c.st, doc.anims, W.CURSOR_ANIM); W.tick(c.st, c.obj, c.home) end
    inst.csr[#inst.csr + 1] = c
    if p.f >= 128 then break end
    pid, n = p.next, n + 1
  end
end

-- ---- drawing ---------------------------------------------------------------------------------------------
function W.image(f, doc, tex)
  f._xd21img = f._xd21img or {}
  local c = f._xd21img
  if c[tex] ~= nil then return c[tex] or nil end
  local rel = doc.tex and doc.tex[tex]
  local s = rel and f.cache and f.cache:read(rel)
  local ok, rgba, w, h = false, nil, nil, nil
  if s then ok, rgba, w, h = pcall(require("src.xd.XdGtx").decode, s) end
  if not (ok and rgba) then c[tex] = false; return nil end
  local data = love.image.newImageData(w, h, "rgba8", rgba)
  c[tex] = { img = love.graphics.newImage(data), w = w, h = h, quads = {} }
  return c[tex]
end

-- (pure) the quad and the size a part draws with at an element's w x h: u, v, uw, vh, flipX, flipY
function W.uv(p, w, h)
  local u, v, uw, vh = p.u, p.v, math.abs(p.w), math.abs(p.h)
  local aw, ah = math.abs(w), math.abs(h)
  if aw ~= uw and uw > 2 then u, uw = u + 1, uw - 2 end -- 0x8010D2E8: another size -> the texel inset
  if ah ~= vh and vh > 2 then v, vh = v + 1, vh - 2 end
  return u, v, uw, vh, (w < 0) ~= (p.w < 0), (h < 0) ~= (p.h < 0)
end

-- draw a part at 640 x 480 (x, y, w, h) with the colour (0..255)
function W.drawPart(f, doc, partId, x, y, w, h, col, ox, oy, s, sx, sy)
  local p = doc.parts[partId]
  if not p or p.tex == 0 then return false end
  local im = W.image(f, doc, p.tex)
  if not im then return false end
  local g = love.graphics
  local u, v, uw, vh, fx, fy = W.uv(p, w, h)
  if uw <= 0 or vh <= 0 then return false end
  local key = u .. ":" .. v .. ":" .. uw .. ":" .. vh
  local q = im.quads[key]
  if not q then q = g.newQuad(u, v, uw, vh, im.w, im.h); im.quads[key] = q end
  local aw, ah = math.abs(w) * (sx or 1), math.abs(h) * (sy or 1)
  local cx, cy = x + math.abs(w) / 2, y + math.abs(h) / 2 -- the scale keeps the element's middle
  local kx, ky = aw / uw * s, ah / vh * s
  g.setColor(col[1] / 255, col[2] / 255, col[3] / 255, col[4] / 255)
  g.draw(im.img, q, ox + cx * s, oy + cy * s, 0, fx and -kx or kx, fy and -ky or ky, uw / 2, vh / 2)
  return true
end

-- draw a window instance; opts.show(el, k) -> false hides an element, opts.text(el, x, y, w, h, a)
-- draws a text element, opts.part(el, k) -> another part id; ox, oy, s = the 640 x 480 frame's origin / scale
function W.draw(f, inst, ox, oy, s, opts)
  if not inst then return false end
  opts = opts or {}
  local doc = inst.doc
  local wo = inst.obj
  if math.floor(wo.flags / 2) % 2 == 1 then return true end
  for k, el in ipairs(inst.els) do
    local e, o = el.e, el.obj
    if math.floor(o.flags / 2) % 2 == 0 and (not opts.show or opts.show(el, k) ~= false) then
      local x, y = wo.x + o.x, wo.y + o.y
      local col = { o.col[1] * wo.col[1] / 255, o.col[2] * wo.col[2] / 255, o.col[3] * wo.col[3] / 255, o.col[4] * wo.col[4] / 255 }
      local part = (opts.part and opts.part(el, k)) or o.part
      local pr = part and part ~= 0 and doc.parts[part]
      if pr and pr.ttype == 0x12 and pr.tex ~= 0 then W.drawPart(f, doc, part, x, y, e.w, e.h, col, ox, oy, s, o.sx * wo.sx, o.sy * wo.sy)
      elseif pr and opts.shapes ~= false and ((pr.n2 and require("src.xd.Xd24Msg").SHAPES[pr.n2]) or (pr.ttype == 0x30 and opts.backdrops)) and require("src.xd.Xd24Msg").ON then -- xd20 (r24 menus): the kind-2 shapes N 0 / 1 / 2 / 4 / 5 and (opts.backdrops) the kind-3 backdrops (Xd24Msg)
        local X = require("src.xd.Xd24Msg")
        local okS, drawnS = pcall(function() if pr.ttype == 0x30 then return X.drawBackdrop(f, doc, part, x, y, e.w, e.h, col, ox, oy, s, opts.dt) end return X.drawShape(f, doc, pr.n2, part, x, y, e.w, e.h, col, ox, oy, s) end)
        if not (okS and drawnS) and opts.other then opts.other(el, x, y, e.w, e.h, col[4] / 255) end
      elseif pr then if opts.other then opts.other(el, x, y, e.w, e.h, col[4] / 255) end
      elseif e.text and e.text ~= 0 and opts.text then opts.text(el, x, y, math.abs(e.w), math.abs(e.h), col[4] / 255)
      elseif opts.other then opts.other(el, x, y, e.w, e.h, col[4] / 255) end -- a part this port does not draw from data (kind 2: the capsules)
    end
  end
  for _, c in ipairs(inst.csr or {}) do
    local o = c.obj
    if math.floor(o.flags / 2) % 2 == 0 then
      local col = { o.col[1] * wo.col[1] / 255, o.col[2] * wo.col[2] / 255, o.col[3] * wo.col[3] / 255, o.col[4] * wo.col[4] / 255 }
      W.drawPart(f, doc, o.part or c.part, wo.x + o.x, wo.y + o.y, c.w, c.h, col, ox, oy, s, o.sx, o.sy)
    end
  end
  return true
end

-- xd20 (r22 menus): THE KIND-2 PICTURE PARTS (the capsules). 0x80115E68 keeps a kind-2 part's u32 (its first
-- variant's +0x08: 0x0001000N) in the element; the draw 0x8010DBAC switches on N (table 0x803D5240). N 6 / 7
-- (parts 0xBD / 0xC3, compared by id at 0x8010DD4C / 0x8010DDEC) draw a 3-SLICE CAPSULE (0x800643D8): the cap
-- part at the element's x, y at the cap's own size, the middle part stretched to w - 2 caps, the cap again
-- mirrored at the right; style 0 = caps 0xBB / middle 0xBC, style 1 = 0xBF / 0xC0; white x the element's
-- alpha; the capsule of the TOP window pulses (0x8006439C -> 0x80064664: alpha 128 + 127 (1 + cos(2 pi t / 0.5))
-- / 2), the others stay at 255 (0x80064360). The other N's (0 a colour quad, 1 / 4 / 5 / 8 frames) are not
-- ported. Cache 22 keeps N (part.n2): 0x317 / 0x318 (N 6 / 7) draw the same capsules.
W.CAPSULES = { [0xBD] = { cap = 0xBB, mid = 0xBC }, [0xC3] = { cap = 0xBF, mid = 0xC0 } }
function W.capsulePulse(t) return math.min(255, 128 + 127 * (1 + math.cos(2 * math.pi * (t or 0) / 0.5)) * 0.5) end
-- (pure) the capsule's three pieces { part, x, y, w, h, mirror } for an element x, y, w
W.CAPSULE_N = { [6] = { cap = 0xBB, mid = 0xBC }, [7] = { cap = 0xBF, mid = 0xC0 } } -- cacheVersion 22: the part's N (Xd21MenuImport n2)
function W.capsuleOf(doc, part)
  local p = doc and doc.parts and doc.parts[part]
  if p and p.n2 and W.CAPSULE_N[p.n2] then return W.CAPSULE_N[p.n2] end
  return W.CAPSULES[part]
end
function W.capsulePieces(doc, part, x, y, w)
  local c = W.capsuleOf(doc, part)
  local cp, mp = c and doc.parts[c.cap], c and doc.parts[c.mid]
  if not (cp and mp) then return nil end
  local cw = math.abs(cp.w)
  local mw = math.max(0, math.abs(w) - 2 * cw)
  return { { c.cap, x, y, cw, math.abs(cp.h), false }, { c.mid, x + cw, y, mw, math.abs(mp.h), false }, { c.cap, x + cw + mw, y, cw, math.abs(cp.h), true } }
end
function W.drawCapsule(f, doc, part, x, y, w, alpha, top, t, ox, oy, s)
  local pcs = W.capsulePieces(doc, part, x, y, w)
  if not pcs then return false end
  local a = (alpha or 255) * (top and W.capsulePulse(t) or 255) / 255
  for _, q in ipairs(pcs) do
    W.drawPart(f, doc, q[1], q[2], q[3], q[6] and -q[4] or q[4], q[5], { 255, 255, 255, a }, ox, oy, s)
  end
  return true
end

-- the elements of a chain by picture part, in order: rows[part] = { el, el, ... }
function W.byPart(inst)
  local rows = {}
  for _, el in ipairs(inst.els) do
    local p = el.e.part
    rows[p] = rows[p] or {}
    rows[p][#rows[p] + 1] = el
    el.row = #rows[p]
  end
  return rows
end

return W
