-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLE TRANSITIONS (move fx round 7), from start.dol. User bug: "battle transitions aren't
-- working". Until now the port cut straight from the field to the battle and back.
--
-- THE GAME (0x8020DAD0, run by natives 102 / 152 and Battle Mode):
--   * the battle row's +0x10 picks a row of the transition table (fx/Fx7Import): the field's last
--     frame is copied (EFB copy 0x801C432C) when the row says so, the row's SETTER installs a draw
--     callback that the fade system (0x801C43F4, every frame, record 0x80456E30) calls with
--     (active, copy, fade elapsed, fade time, own elapsed, own time), the row's sound starts, and
--     fade type 9 is set: mode 4 = HELD (the fade timer does not run). The process then changes to
--     the battle (0x8011288C) - the field stops drawing, the callback draws over an empty frame.
--   * the battle's start (0x801EFA08 -> 0x801C41C8 (8, 1.0)): mode 3, a 1.0 s timer - every
--     callback reads elapsed / time as the REVEAL progress (r): its layers fade by (1 - r) while
--     the battle draws below; at 1.0 the record goes idle and the callback is dropped.
--   * the battle's end (0x801EFF4C): fade type 3 = to black over 1.0 s, waited for; back on the
--     field 0x8020DD18: type 2 = from black over 0.5 s (skipped when the lost battle's flag 0xE05
--     is set: the whiteout warps instead).
-- The callbacks (all 640 x 480, GX blend SRCALPHA / INVSRCALPHA; 0x801C63C0 draws the copy as a
-- quad centred on a point, scaled, turned by an angle, alpha 255 * (1 - a) * (1 - r)):
--   black  (0x801C54FC)  a black screen whose alpha is 1 - r (0x801C6688)
--   fade   (0x801C5530)  black, and over it the copy with alpha (1 - own) (1 - r)
--   swirl  (0x801C6008; 0x801C5F6C sideways, 0x801C5ED0 up / down)  the copy keeps being taken
--          EVERY frame (0x800DC390 with a callback returning 1): a feedback picture. Per frame:
--          the copy at the centre (alpha 1 - r), then twice more: shifted by d (resp. 1.5 d) on the
--          axis, turned by n / (45 (1 - r) + 1) degrees (resp. -1.5 times that), a = 0.4. d grows
--          by v per frame (v 0.3 / 3, |d| capped at 128 / 3), v grows by 0.5 r per frame; a coin
--          (0x800E0C04 mod 2) flips the direction.
--   ring   (0x801C4CB8)  the same feedback with two copies at +-d (a = 0.5; v 0.1 / 3, cap 16 / 3)
--          and common.fsys wipe_ball01 (a ball outline) scaled 1 + n / 150 over the centre, its
--          alpha masking the copy (TEV: tex 0 alpha x vertex alpha; colour from the copy - the
--          second stage's register colour is not traced: RECONSTRUCTED as the copy's colour)
--   balls  (0x801C5898)  black, the copy fading out over the own timer, and two wipe_ball00 balls
--          rolling (angle 360 * step / 804.248 = a 128-radius wheel) from (-128, 364) right and
--          from (768, 116) left, speed +4 per frame up to 48, x kept in -256..896, eleven trail
--          copies shifted every 4th frame with alpha 255 - 21 k
--   ripple (0x801C55D8)  black, the copy on a 41 x 31 grid of 16-pixel cells (0x801C71B0) run by
--          the damped wave equation (0x801C7090: c 0.7, d 1, t 1, mu 0.001; 0x801C6EE4 two
--          height buffers) from five drops (0x801C6D78: centre 16, corners 8, half on the eight
--          neighbours), drawn LIT by the heights' normals (0x800D5F34) - the light is the scene's
--          (0x800FE4D4, not traced): RECONSTRUCTED as one light from the upper left; the copy fades
--          over the own timer
-- PORT TIMING (RECONSTRUCTED): the game holds the field part until the battle has loaded; the
-- port's battle is ready at once, so the field part lasts the row's own timer (2.5 s / 0.5 s /
-- 0.1 s), then the 1.0 s reveal. The battle does not update during the field part.

local M = {}
M.DISABLE = false
M.REVEAL = 1.0       -- 0x801EFA44: fade type 8, 1.0 s
M.OUT = 1.0          -- 0x801EFF44: fade type 3, 1.0 s
M.BACK = 0.5         -- 0x8020DD10: fade type 2, 0.5 s
M.STEP = 1 / 60
M.FALLBACK = { copy = 1, time = 2.5, kind = "rand2" } -- an older cache without colosseum_fx7 (RECONSTRUCTED: the most used row)
M.stats = { started = 0, kinds = {}, revealed = 0, outs = 0, backs = 0, frames = 0, lastKind = nil, lastRow = nil, err = nil }

-- the setters (start.dol code addresses) -> what their callback draws
M.SETTERS = {
  [0x801C4864] = "black", [0x801C488C] = "fade", [0x801C4A1C] = "swirlH", [0x801C48B4] = "swirlH",
  [0x801C49F4] = "swirlV", [0x801C499C] = "rand2", [0x801C4904] = "rand3", [0x801C4974] = "balls",
  [0x801C48DC] = "ripple", [0x801C483C] = "ring",
}

local lg = love and love.graphics

-- ---- data ---------------------------------------------------------------------------------
function M.data(f)
  if M._doc ~= nil and M._docCache == (f and f.cache) then return M._doc or nil end
  M._docCache = f and f.cache
  local ok, d = pcall(function() return f.cache:loadLua("data/generated/colosseum_fx7.lua") end)
  M._doc = (ok and type(d) == "table") and d or false
  return M._doc or nil
end

-- the row of battle `id` (pure): { copy, sound, time, kind }
function M.rowFor(doc, id, rand)
  rand = rand or math.random
  local r = M.FALLBACK
  if doc and doc.battles and doc.rows then
    local i = doc.battles[id]
    local row = i and doc.rows[i]
    if row then r = { copy = row.copy, sound = row.sound, time = row.time, kind = M.SETTERS[row.setter] or "black", index = i } end
  end
  local kind = r.kind
  if kind == "rand2" then kind = (rand(2) - 1) == 1 and "swirlV" or "swirlH"        -- 0x801C499C: 0 -> 0x801C5F6C, 1 -> 0x801C5ED0
  elseif kind == "rand3" then local k = rand(3) - 1; kind = k == 0 and "swirlH" or k == 1 and "swirlV" or "balls" end -- 0x801C4904
  return { copy = r.copy, sound = (r.sound or 0) > 0 and r.sound or nil, time = r.time or 2.5, kind = kind, index = r.index }
end

-- ---- the per-frame state (pure; one game frame) ------------------------------------------------
function M.newState(kind, rand)
  rand = rand or math.random
  local s = { kind = kind, n = 0, own = 0, d = 0 }
  if kind == "swirlH" or kind == "swirlV" then
    s.v, s.lim = 0.3 / 3, 128 / 3                -- 0x801C6274 then 0x801C68D4 (/ 3)
    if rand(2) - 1 == 0 then s.v, s.lim = -s.v, -s.lim end -- the coin: direction flipped
  elseif kind == "ring" then
    s.v, s.lim = 0.1 / 3, 16 / 3                 -- 0x801C53BC
  elseif kind == "balls" then
    s.v, s.speed, s.max = 4, 0, 48               -- 0x801C5D60
    s.balls = { { x = -128, y = 364, a = 0, dir = 1, trail = {} }, { x = 768, y = 116, a = 0, dir = -1, trail = {} } }
    for _, b in ipairs(s.balls) do for k = 1, 11 do b.trail[k] = { x = b.x, y = b.y, a = 0 } end end
  elseif kind == "ripple" then
    M.rippleInit(s)
  end
  return s
end

-- one frame: r = the reveal progress (0 while the field part runs)
function M.step(s, r)
  s.n = s.n + 1
  if s.v and (s.kind == "swirlH" or s.kind == "swirlV" or s.kind == "ring") then
    local d = s.d + s.v                          -- 0x801C6008 / 0x801C4D60
    s.d = d
    if s.v >= 0 then
      s.v = s.v + 0.5 * r
      if d >= s.lim then s.d = s.lim end
    else
      s.v = s.v - 0.5 * r
      if d <= s.lim then s.d = s.lim end
    end
  elseif s.kind == "balls" then
    s.speed = math.min(s.speed + s.v, s.max)     -- 0x801C5904
    local turn = 360 * s.speed / 804.248
    for _, b in ipairs(s.balls) do
      if s.n % 4 == 0 then                       -- the trail shifts every 4th frame
        for k = 11, 2, -1 do local p, q = b.trail[k], b.trail[k - 1]; p.x, p.y, p.a = q.x, q.y, q.a end
        b.trail[1].x, b.trail[1].y, b.trail[1].a = b.x, b.y, b.a
      end
      local a = b.a + b.dir * turn
      if a < 0 then a = a + 360 elseif a >= 360 then a = a - 360 end
      b.a = a
      b.x = math.max(-256, math.min(896, b.x + b.dir * s.speed))
    end
  elseif s.kind == "ripple" then
    M.rippleStep(s)
  end
end

-- ---- the water grid (0x801C71B0 / 0x801C6EE4 / 0x801C6D78) ------------------------------------
M.GW, M.GH = 40, 30
function M.rippleInit(s)
  local c, d, t, mu = 0.7, 1, 1, 0.001
  local den = mu * t + 2
  local f = c * c * t * t / (d * d)
  s.k1, s.k2, s.k3 = (4 - 8 * f) / den, (mu * t - 2) / den, 2 * f / den
  local W, H = M.GW + 1, M.GH + 1
  s.h0, s.h1 = {}, {}
  for i = 1, W * H do s.h0[i], s.h1[i] = 0, 0 end
  local function poke(x, y, v)
    if x < 0 or y < 0 or x > M.GW or y > M.GH then return end
    local i = y * W + x + 1
    s.h0[i] = s.h0[i] - v
  end
  local function drop(x, y, v)
    x, y = math.floor(x / d), math.floor(y / d)
    poke(x, y, v)
    for dy = -1, 1 do for dx = -1, 1 do if dx ~= 0 or dy ~= 0 then poke(x + dx, y + dy, v * 0.5) end end end
  end
  drop(20, 15, 16); drop(6.25, 6.25, 8); drop(33.75, 23.75, 8); drop(33.75, 6.25, 8); drop(6.25, 23.75, 8)
end

function M.rippleStep(s)
  local W, H = M.GW + 1, M.GH + 1
  local cur, old = s.h0, s.h1
  for y = 1, H - 2 do
    for x = 1, W - 2 do
      local i = y * W + x + 1
      old[i] = s.k1 * cur[i] + s.k2 * old[i] + s.k3 * (cur[i - 1] + cur[i + 1] + cur[i - W] + cur[i + W])
    end
  end
  s.h0, s.h1 = old, cur
end

-- ---- drawing (LOVE) ---------------------------------------------------------------------------
local RING_SHADER = [[
uniform Image cap;
uniform vec2 size;
vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
  vec4 m = Texel(tex, tc);
  vec4 c = Texel(cap, sc / size);
  return vec4(c.rgb, m.a * color.a);
}
]]

-- the copy (an image the size of the view) centred at (cx, cy) of the 640 x 480 frame
local function drawCopy(T, img, cx, cy, scale, deg, alpha)
  if not img or alpha <= 0 then return end
  local w, h = img:getDimensions()
  lg.setColor(1, 1, 1, alpha)
  lg.draw(img, cx, cy, math.rad(deg), scale * 640 / w, scale * 480 / h, w / 2, h / 2)
end

local function ballImage(T, name)
  T.imgs = T.imgs or {}
  if T.imgs[name] == nil then
    local ok, img = pcall(function() local ui = require("src.colosseum.field.GameUi").get(T.f); return ui and ui:texImage(name) end)
    T.imgs[name] = (ok and img) or false
  end
  return T.imgs[name] or nil
end

function M.drawLayers(T, r)
  local s, kind = T.st, T.kind
  local own = math.min(1, T.own / math.max(T.time, 1e-3))
  local k = 1 - r
  if kind == "black" then
    lg.setColor(0, 0, 0, k); lg.rectangle("fill", 0, 0, 640, 480)
  elseif kind == "fade" then
    lg.setColor(0, 0, 0, k); lg.rectangle("fill", 0, 0, 640, 480)
    drawCopy(T, T.copy, 320, 240, 1, 0, (1 - own) * k)
  elseif kind == "swirlH" or kind == "swirlV" then
    local src = T.prev or T.copy
    drawCopy(T, src, 320, 240, 1, 0, k)
    local ang = s.n / (45 * k + 1)
    local x1, y1, x2, y2 = 320, 240, 320, 240
    if kind == "swirlH" then x1, x2 = 320 + s.d, 320 + 1.5 * s.d else y1, y2 = 240 + s.d, 240 + 1.5 * s.d end
    drawCopy(T, src, x1, y1, 1, ang, 0.6 * k)
    drawCopy(T, src, x2, y2, 1, -1.5 * ang, 0.6 * k)
  elseif kind == "ring" then
    local src = T.prev or T.copy
    drawCopy(T, src, 320, 240, 1, 0, k)
    drawCopy(T, src, 320 + s.d, 240, 1, 0, 0.5 * k)
    drawCopy(T, src, 320 - s.d, 240, 1, 0, 0.5 * k)
    local mask = ballImage(T, "wipe_ball01")
    if mask and src then
      if not M._ringShader then local ok, sh = pcall(lg.newShader, RING_SHADER); M._ringShader = ok and sh or false end
      local sh = M._ringShader
      if sh then
        local cw, ch = T.cw, T.ch
        pcall(sh.send, sh, "cap", src); pcall(sh.send, sh, "size", { cw, ch })
        lg.setShader(sh)
        local mw, mh = mask:getDimensions()
        local sc = 1 + s.n / 150
        lg.setColor(1, 1, 1, k)
        lg.draw(mask, 320, 240, 0, 256 * sc / mw, 256 * sc / mh, mw / 2, mh / 2)
        lg.setShader()
      end
    end
  elseif kind == "balls" then
    lg.setColor(0, 0, 0, k); lg.rectangle("fill", 0, 0, 640, 480)
    drawCopy(T, T.copy, 320, 240, 1, 0, (1 - own) * k)
    local img = ballImage(T, "wipe_ball00")
    if img then
      local iw, ih = img:getDimensions()
      for _, b in ipairs(s.balls) do
        for i = 11, 1, -1 do
          local p = b.trail[i]
          lg.setColor(1, 1, 1, math.floor((255 - 21 * i) * k) / 255)
          lg.draw(img, p.x, p.y, math.rad(p.a), 256 / iw, 256 / ih, iw / 2, ih / 2)
        end
        lg.setColor(1, 1, 1, k)
        lg.draw(img, b.x, b.y, math.rad(b.a), 256 / iw, 256 / ih, iw / 2, ih / 2)
      end
    end
  elseif kind == "ripple" then
    lg.setColor(0, 0, 0, k); lg.rectangle("fill", 0, 0, 640, 480)
    M.drawRipple(T, (1 - own) * k)
  end
  lg.setColor(1, 1, 1, 1)
end

function M.drawRipple(T, alpha)
  local s = T.st
  if not T.copy or alpha <= 0 then return end
  local W, H = M.GW + 1, M.GH + 1
  if not T.mesh then
    local verts, map = {}, {}
    for y = 0, M.GH do for x = 0, M.GW do verts[#verts + 1] = { x * 16, y * 16, x / M.GW, y / M.GH, 1, 1, 1, 1 } end end
    for y = 0, M.GH - 1 do for x = 0, M.GW - 1 do
      local i = y * W + x + 1
      map[#map + 1] = i; map[#map + 1] = i + 1; map[#map + 1] = i + W
      map[#map + 1] = i + 1; map[#map + 1] = i + W + 1; map[#map + 1] = i + W
    end end
    local ok, mesh = pcall(lg.newMesh, verts, "triangles", "stream")
    if not ok then T.mesh = false; return end
    mesh:setVertexMap(map)
    mesh:setTexture(T.copy)
    T.mesh = mesh
  end
  if not T.mesh then return end
  -- RECONSTRUCTED shading: one light from the upper left, flat water = full brightness
  local h = s.h0
  local lx, ly, lz = -0.45, -0.45, 0.77
  for y = 0, M.GH do
    for x = 0, M.GW do
      local i = y * W + x + 1
      local hl = h[x > 0 and i - 1 or i]; local hr = h[x < M.GW and i + 1 or i]
      local hu = h[y > 0 and i - W or i]; local hd = h[y < M.GH and i + W or i]
      local nx, ny, nz = hl - hr, hu - hd, 8 -- RECONSTRUCTED scale (the normal buffer's z is not traced)
      local inv = 1 / math.sqrt(nx * nx + ny * ny + nz * nz)
      local dl = (nx * lx + ny * ly + nz * lz) * inv / lz
      local c = math.max(0, math.min(1.4, dl))
      T.mesh:setVertexAttribute(i, 3, c, c, c, alpha)
    end
  end
  lg.setColor(1, 1, 1, 1)
  lg.draw(T.mesh)
end

-- the composite for this frame into T.cur (view-sized canvas), the previous one kept as the copy
function M.render(T, r)
  local cw, ch = T.cw, T.ch
  T.cur = T.cur or lg.newCanvas(cw, ch)
  lg.push("all")
  lg.setCanvas(T.cur)
  lg.origin()
  if r > 0 then lg.clear(0, 0, 0, 0) else lg.clear(0, 0, 0, 1) end
  lg.scale(cw / 640, ch / 480)
  lg.setBlendMode("alpha")
  M.drawLayers(T, r)
  lg.pop()
  if (T.kind == "swirlH" or T.kind == "swirlV" or T.kind == "ring") and r == 0 then
    -- the frame just made is next frame's copy. During the reveal the game's copy also holds the
    -- battle below (RECONSTRUCTED: the port keeps the last field-part frame as the copy then)
    T.cur, T.prev = T.prev or lg.newCanvas(cw, ch), T.cur
    T.show = T.prev
  elseif T.kind == "swirlH" or T.kind == "swirlV" or T.kind == "ring" then
    if T.cur == T.prev then T.cur = lg.newCanvas(cw, ch) end
    T.show = T.cur
  else
    T.show = T.cur
  end
end

-- ---- the field side -------------------------------------------------------------------------
local function viewOf(f)
  local ok, L = pcall(f.layout, f)
  local v = ok and L and L.view
  if not v then local w, h = lg.getDimensions(); return { x = 0, y = 0, w = w, h = h }, L end
  return v, L
end

-- the field's last frame (its own draw into a canvas, cut to the view)
function M.copyField(f, drawField)
  local W, H = lg.getDimensions()
  local v = viewOf(f)
  local full = lg.newCanvas(W, H)
  lg.push("all")
  lg.setCanvas({ full, depth = true })
  lg.origin()
  lg.clear(0, 0, 0, 1)
  local ok, err = pcall(drawField)
  lg.pop()
  if not ok then M.stats.err = tostring(err) end
  local cw, ch = math.max(1, math.floor(v.w)), math.max(1, math.floor(v.h))
  local cut = lg.newCanvas(cw, ch)
  lg.push("all")
  lg.setCanvas(cut); lg.origin(); lg.clear(0, 0, 0, 1)
  lg.setColor(1, 1, 1, 1)
  lg.draw(full, -v.x, -v.y)
  lg.pop()
  full:release()
  return cut, cw, ch
end

function M.begin(f, id, drawField, rand, row) -- xd44s: + row (XD's rows come from M.XD, not the cache's colosseum_fx7)
  local row = row or M.rowFor(M.data(f), id, rand)
  local T = { f = f, id = id, kind = row.kind, time = row.time, row = row, phase = "field", t = 0, own = 0, acc = 0 }
  local ok, copy, cw, ch = pcall(M.copyField, f, drawField)
  if not ok or not copy then M.stats.err = tostring(copy); return nil end
  T.copy, T.cw, T.ch = copy, cw, ch
  if row.copy == 0 and T.kind ~= "black" then T.copy = nil end
  T.st = M.newState(T.kind, rand)
  if row.sound then pcall(function() require("src.colosseum.ColosseumAudio").play(row.sound, f.cache) end) end
  M.stats.started = M.stats.started + 1
  M.stats.kinds[T.kind] = (M.stats.kinds[T.kind] or 0) + 1
  M.stats.lastKind, M.stats.lastRow = T.kind, row.index
  return T
end

function M.release(T)
  if not T then return end
  for _, k in ipairs({ "copy", "cur", "prev" }) do if T[k] and T[k].release then pcall(T[k].release, T[k]) end; T[k] = nil end
  if T.mesh then pcall(T.mesh.release, T.mesh); T.mesh = nil end
end

-- the reveal progress now
function M.reveal(T)
  if T.phase == "field" then return 0 end
  return math.min(1, T.t / M.REVEAL)
end

-- advance by dt in game frames; returns true while the transition still runs
function M.update(T, dt)
  T.acc = T.acc + dt
  local n = 0
  while T.acc >= M.STEP and n < 8 do
    T.acc = T.acc - M.STEP; n = n + 1
    if T.phase == "field" and (T.pre or 0) > 0 then -- xd46s: the still field before the swirl (XD wild rows)
      T.pre = T.pre - M.STEP
      if T.pre <= 1e-6 then T.pre = 0 end -- xd48s: 30 x 1/60 leaves a float crumb
      if T.pre <= 0 and T.onSwirl then local cb = T.onSwirl; T.onSwirl = nil; pcall(cb) end -- xd48s: the swirl (fade 9) starts now
    elseif T.phase == "field" then
      T.own = T.own + M.STEP
      M.step(T.st, 0)
      if T.own >= T.time then T.phase = "reveal"; T.t = 0; M.stats.revealed = M.stats.revealed + 1 end
    else
      T.own = T.own + M.STEP
      T.t = T.t + M.STEP
      M.step(T.st, M.reveal(T))
      if T.t >= M.REVEAL then T.phase = "over"; return false end
    end
  end
  if n == 8 then T.acc = 0 end
  return true
end

-- draw the transition over the view (after the battle has drawn, or over black)
function M.draw(T, f)
  local r = M.reveal(T)
  M.stats.frames = M.stats.frames + 1
  local t0 = love.timer.getTime()
  M.render(T, r)
  local v = viewOf(f)
  lg.push("all")
  lg.origin()
  lg.setColor(1, 1, 1, 1)
  lg.setBlendMode("alpha", "premultiplied")
  if T.show then lg.draw(T.show, v.x, v.y, 0, v.w / T.cw, v.h / T.ch) end
  lg.pop()
  local ms = (love.timer.getTime() - t0) * 1000
  M.stats.maxMs = math.max(M.stats.maxMs or 0, ms)
  M.stats.ms = ms
end

-- a black rectangle over the view (the battle's end / the field's return)
function M.black(f, a)
  if a <= 0 then return end
  local v = viewOf(f)
  lg.push("all"); lg.origin(); lg.setColor(0, 0, 0, math.min(1, a)); lg.rectangle("fill", v.x, v.y, v.w, v.h); lg.pop()
end

-- ---- install: FieldBattle18's start gets the transition, the battle's end its fades ------------
function M.install(FB)
  if FB._trans7 then return end
  FB._trans7 = true
  local oStart = FB.start
  FB.start = function(scripts, vm, th, id, kind, ...)
    local f = scripts and scripts.f
    local T
    if f and not M.DISABLE and lg and not f.battle then
      local drawField = function() local F = getmetatable(f) and getmetatable(f).__index; local d = rawget(f, "draw") or (F and F.draw); if d then d(f) end end
      local okT, t = pcall(M.begin, f, id, drawField)
      if okT then T = t else M.stats.err = tostring(t) end
    end
    local r = oStart(scripts, vm, th, id, kind, ...)
    if T and f.battle then
      f._trans7 = T
      M.hookField(f)
      M.hookBattle(f, f.battle)
    elseif T then
      M.release(T)
    end
    return r
  end
end

function M.hookBattle(f, b)
  if b._trans7 then return end
  b._trans7 = true
  local oUpdate = b.update
  b.update = function(self, dt, ...)
    local T = f._trans7
    if T and T.phase == "field" then return end -- the battle is "loading": it starts with the reveal
    if self.phase == "done" and not self.finished and not M.DISABLE then
      self._t7out = (self._t7out or 0) + math.min(dt or 0, 1 / 20)
      if self._t7out < M.OUT then return end   -- 0x801EFF4C: to black over 1.0 s first
      if not self._t7counted then self._t7counted = true; M.stats.outs = M.stats.outs + 1 end
      local res = self.result
      local r = oUpdate(self, dt, ...)
      if self.finished and (res == nil or res == "won") and not f.battle then
        f._trans7back = { t = 0 }                 -- 0x8020DD18: the field comes back from black over 0.5 s
        M.stats.backs = M.stats.backs + 1
      end
      return r
    end
    return oUpdate(self, dt, ...)
  end
end

function M.hookField(f)
  if f._trans7hooked then return end
  f._trans7hooked = true
  local oUpdate, oDraw = f.update, f.draw
  f.update = function(self, dt, ...)
    local T = self._trans7
    if T then
      if not M.update(T, dt or 0) then M.release(T); self._trans7 = nil end
    end
    local B = self._trans7back
    if B and not self.battle then
      B.t = B.t + (dt or 0)
      if B.t >= M.BACK then self._trans7back = nil end
    end
    return oUpdate(self, dt, ...)
  end
  f.draw = function(self, ...)
    local T = self._trans7
    if T and T.phase == "field" and self.battle then
      lg.clear(0, 0, 0, 1)
      local okD, e = pcall(M.draw, T, self)
      if not okD then M.stats.err = tostring(e); M.release(T); self._trans7 = nil end
      return
    end
    local r = oDraw(self, ...)
    if T and self.battle then
      local okD, e = pcall(M.draw, T, self)
      if not okD then M.stats.err = tostring(e); M.release(T); self._trans7 = nil end
    end
    local b = self.battle
    if b and b._t7out then M.black(self, b._t7out / M.OUT) end
    local B = self._trans7back
    if B and not self.battle then M.black(self, 1 - B.t / M.BACK) end
    return r
  end
end

-- ---- POKEMON XD (-- xd44s): the same transition system, FROM CODE (XD start.dol) -----------------
-- The battle runner 0x801F0E94 (battle row = 0x801F19CC (id)): a row of kind 0x0F fades to black (type 3, 0.5 s); any
-- other gets 0x801A7780 (9, setter, copy, 1.0, time) at 0x801F1020 = Colosseum's 0x801C4164 (fade type 9, held) - the
-- row picked by the BATTLE ROW's +0x14 (0x801F16D0) from the table 0x804137C0 (0x801F155C: 12-byte rows, count
-- [r13 - 0x78B8]): +0 u8 copy (0x801F1520), +2 u16 sound (0x801F14F0), +4 f32 time (0x801F1508), +8 the setter
-- (0x801F1544). The setters install their callback with 0x801A79A4.
-- XD's swirl callbacks 0x801B613C (sideways, mode 2) / 0x801B6078 (up / down, mode 8) -> core 0x801B6200, init
-- 0x801B64D4: Colosseum's 0x801C5F6C / 0x801C5ED0 / 0x801C6008 / 0x801C6274 instruction for instruction (masked compare)
-- with the same constants (0.3, 128, -1, 0.5, 0.4, 1.5, 45, 320 x 240, 255); XD adds a render-target check (0x802A9D20 /
-- 0x8000E8CC) and draws the copy through a matrix (0x801B6628 vs 0x801C63C0: not traced, taken as the same picture).
-- The setter 0x801A856C = random(2) (0x801B70C0): 0 -> sideways, else up / down = Colosseum's rand2; 0x801A84D4 = rand3.
-- The battle's end 0x801EF4E0: fade type 3 (to black) over 1.0 s (or type 0x18 + callback 0x801A8164 for 2.5 s when
-- 0x801F1E80 / 0x801F1E2C (0) say so - not ported), as Colosseum's 0x801EFF4C. The field's return fade (Colosseum
-- 0x8020DD18, 0.5 s from black) is NOT traced in XD: RECONSTRUCTED as Colosseum's.
-- (xdcache34: cache 34 carries the rows' +0x14 + the table - rowForXd reads them; the list below is the v33 fallback.)
-- Battle rows' +0x14 were not in the XD cache <= 33, so only the POKe SPOT wild
-- battles are listed here (common_rel battle rows 9 / 10 / 11, kind 0x0C, all +0x14 = 6 -> row 6: copy, sound 0x22,
-- 2.5 s, 0x801A856C). Dolphin spb3 (XD dumps are 30 fps, XD-BFX-17): the swirl f60 .. f125 = ~2.2 s, then the battle fades in.
M.XD = {
  SETTERS = { [0x801A856C] = "rand2", [0x801A84D4] = "rand3", [0x801A85EC] = "swirlH", [0x801A85C4] = "swirlV", [0x801A8544] = "balls" },
  ROWS = { [6] = { copy = 1, sound = 0x22, time = 2.5, setter = 0x801A856C } },
  BATTLES = { [9] = 6, [10] = 6, [11] = 6 },
}

-- (pure) XD battle id -> the row for M.begin (its sound is played by the caller through XD's sound table), or nil
function M.rowForXd(id, rand, doc)
  local i = M.XD.BATTLES[id]
  local row = i and M.XD.ROWS[i]
  -- xdcache34: cache 34's battle rows carry +0x14 (`trans`) and xd_battle4's doc.trans = the table 0x804137C0; a row
  -- whose setter the port draws (M.XD.SETTERS) is taken from the cache (+ the measured hold / pre of M.XD.ROWS[i]);
  -- a cache <= 33 (no trans) or an unported setter keeps the constants above.
  local b = type(doc) == "table" and type(doc.battles) == "table" and doc.battles[id]
  local ci = b and b.trans
  local cr = ci and type(doc.trans) == "table" and doc.trans[ci]
  if cr and cr.setter and M.XD.SETTERS[cr.setter] then
    local k = M.XD.ROWS[ci] or {}
    i, row = ci, { copy = cr.copy, sound = cr.sound, time = cr.time, setter = cr.setter, hold = k.hold, pre = k.pre }
  end
  if not row then return nil end
  rand = rand or math.random
  local kind = M.XD.SETTERS[row.setter] or "black"
  if kind == "rand2" then kind = (rand(2) - 1) == 1 and "swirlV" or "swirlH"
  elseif kind == "rand3" then local k = rand(3) - 1; kind = k == 0 and "swirlH" or k == 1 and "swirlV" or "balls" end
  return { copy = row.copy, time = row.hold or row.time, kind = kind, index = i, xdSound = row.sound, pre = row.pre } -- xd46s: hold / pre
end
-- xd46s: MEASURED (Dolphin spb3, 30 fps dumps = 2 ticks): the box "Oh! It's a wild GLIGAR!" closes f12 .. f15, the field
-- stands still to f27, the swirl runs f27 .. f109 (the game holds the field part until the battle has loaded: 0x801A7780's
-- type 9 is held, not timed - so 2.75 s here, not the row's 2.5), then the 1.0 s reveal (FROM CODE: 0x801EF01C fade type 8,
-- r2 - 0x5360 = 1.0, right after the intro 0x8020AD90) ends ~f140. pre = the still field after the box (f12 -> f27 = 0.5 s).
-- The copy is taken WITHOUT the message box (Dolphin's swirl picture has none; the port started the battle with it open).
M.XD.ROWS[6].hold, M.XD.ROWS[6].pre = 2.75, 0.5

-- XdBattle.start (scripts, id, done) gets the transition (a wild battle: XB.nextWild is set for this start)
function M.installXd(XB)
  if XB._trans7 then return end
  XB._trans7 = true
  local oStart = XB.start
  XB.start = function(scripts, id, done, ...)
    local f = scripts and scripts.f
    local T
    local row = XB.nextWild and M.rowForXd(id, nil, (function() local okD, d = pcall(function() return f and XB.data and XB.data(f) end); return okD and type(d) == "table" and d.xd or nil end)()) -- xdcache34: + the cache's transition rows
    if row and f and not M.DISABLE and lg and not f.battle then
      local drawField = function()
        local F = getmetatable(f) and getmetatable(f).__index; local d = rawget(f, "draw") or (F and F.draw)
        local ev = f.events -- xd46s: the copy without the message / choice box (restored after)
        local b0, c0, o0 = ev and ev.box, ev and ev.choiceBox, ev and ev._xd24out -- (+ Xd24Msg's closing fade-out)
        if ev then ev.box, ev.choiceBox, ev._xd24out = nil, nil, nil end
        local ok, err = pcall(function() if d then d(f) end end)
        if ev then ev.box, ev.choiceBox, ev._xd24out = b0, c0, o0 end
        if not ok then error(err) end
      end
      local okT, t = pcall(M.begin, f, id, drawField, nil, row)
      if okT and t and row.pre then t.pre = row.pre end -- xd46s
      if okT then T = t else M.stats.err = tostring(t) end
      -- xd48s FROM CODE: 0x801F1020 starts fade 9 (the swirl) and 0x801F103C plays the row's sound in the same frame, so
      -- the sound waits out the still field (T.pre). MEASURED spb3: box closes f12..f15, still f16..f26, swirl from f27.
      local playSnd = row.xdSound and function() pcall(function() require("src.xd.Xd19Audio").play(f.cache, row.xdSound) end) end
      if T and playSnd and (T.pre or 0) > 0 then T.onSwirl = playSnd elseif T and playSnd then playSnd() end
    end
    local r, e = oStart(scripts, id, done, ...)
    if T and f.battle then
      f._trans7 = T
      M.hookField(f)
      M.hookBattle(f, f.battle)
      M.stats.xd = (M.stats.xd or 0) + 1
    elseif T then
      M.release(T)
    end
    return r, e
  end
end

return M
