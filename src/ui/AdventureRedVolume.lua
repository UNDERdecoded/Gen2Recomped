-- The Adventure Red launcher's Play control: a real-time 3D manga volume.
-- Built once; nothing is allocated per frame; frozen when idle/unfocused;
-- falls back to the flat cover if 3D is unavailable or drawing costs > 4 ms.
local Geo = require("src.ui.AdventureRedVolumeGeometry")
local Art = require("src.ui.AdventureRedVolumeArt")

local Volume = {}
Volume.__index = Volume

Volume.SWAY_DEG, Volume.SWAY_PERIOD = 8, 4.0
Volume.HOVER_YAW, Volume.HOVER_PITCH, Volume.HOVER_EASE = 15, 8, 0.2
Volume.OPEN_DEG, Volume.OPEN_TIME = 150, 0.6
Volume.IDLE_FREEZE = 30
Volume.GUARD_MS, Volume.GUARD_FRAMES = 4.0, 60
Volume.FOVY = 2 * math.atan(18 / 55)   -- Blender 55 mm lens, 36 mm sensor
Volume.CAM_DIST, Volume.CAM_EL = 2.75, math.rad(6)   -- book fills ~85% of its frame
Volume.FLIP_Y = -1                      -- LÖVE canvases flip Y vs this projection (preview-checked)
Volume.MAX_CANVAS_H = 1100              -- device pixels; the hero row can be big
Volume.BOOK_ASPECT = 0.75               -- canvas w:h around the 2:3 book

-- ---------------------------------------------------------------- state
function Volume.newState()
  return setmetatable({ t = 0, phase = "idle", openT = 0, hover = 0, idle = 0,
    frozen = false, fallback = false, opened = false, drawMsAvg = 0, drawMsN = 0,
    rect = { x = 0, y = 0, width = 0, height = 0 } }, Volume)
end

-- A click/tap (source nil) opens the cover; anything during the opening is
-- swallowed, except Start/A (source "key"), which skips straight to boot.
function Volume:press(source)
  if self.phase == "idle" then
    self.phase, self.openT, self.frozen, self.idle = "opening", 0, false, 0
  elseif self.phase == "opening" and source == "key" then
    self.openT = Volume.OPEN_TIME
    self:_finish()
  end
  return true
end

function Volume:_finish()
  if self.phase ~= "done" then self.phase, self.opened = "done", true end
end

-- true exactly once, after the cover has opened
function Volume:consumeOpened()
  if self.opened then self.opened = false return true end
  return false
end

function Volume:update(dt, focused, input)
  if input then self.idle, self.frozen = 0, false end
  -- freezing only pauses the idle sway: an opening always runs to its end,
  -- so Play still boots if the window loses focus right after the click
  if not focused and self.phase ~= "opening" then self.frozen = true return end
  self.idle = self.idle + dt
  if self.phase == "idle" and self.idle >= Volume.IDLE_FREEZE then self.frozen = true return end
  self.frozen = false
  self.t = self.t + dt
  if self.phase == "opening" then
    self.openT = self.openT + dt
    if self.openT >= Volume.OPEN_TIME - 1e-9 then self:_finish() end
  end
end

function Volume:_canvasKey(w, h, dpi)
  return w * 100003 + h * 7 + dpi
end

function Volume:_recordDrawMs(ms)
  local n = math.min(self.drawMsN + 1, Volume.GUARD_FRAMES)
  self.drawMsAvg = self.drawMsAvg + (ms - self.drawMsAvg) / n
  self.drawMsN = n
  if n >= Volume.GUARD_FRAMES and self.drawMsAvg > Volume.GUARD_MS and not self.fallback then
    self.fallback = true
    require("src.core.Logger").warn("adventure red volume: %.1f ms/frame, using the flat cover",
                                    self.drawMsAvg)
  end
end

-- ---------------------------------------------------------------- mat4 (row-major, preallocated)
local function m4() return { 1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1 } end
local function mul(o, a, b)
  for r = 0, 3 do
    local a0, a1, a2, a3 = a[r*4+1], a[r*4+2], a[r*4+3], a[r*4+4]
    for c = 1, 4 do o[r*4+c] = a0*b[c] + a1*b[4+c] + a2*b[8+c] + a3*b[12+c] end
  end
  return o
end
local function set16(o, a,b,c,d, e,f,g,h, i,j,k,l, m,n,p,q)
  o[1],o[2],o[3],o[4],o[5],o[6],o[7],o[8] = a,b,c,d,e,f,g,h
  o[9],o[10],o[11],o[12],o[13],o[14],o[15],o[16] = i,j,k,l,m,n,p,q
  return o
end
local function trans(o, x, y, z) return set16(o, 1,0,0,x, 0,1,0,y, 0,0,1,z, 0,0,0,1) end
local function rotZ(o, a) local c, s = math.cos(a), math.sin(a) return set16(o, c,-s,0,0, s,c,0,0, 0,0,1,0, 0,0,0,1) end
local function rotX(o, a) local c, s = math.cos(a), math.sin(a) return set16(o, 1,0,0,0, 0,c,-s,0, 0,s,c,0, 0,0,0,1) end
local function persp(o, fovy, aspect, n, f)
  local t = 1 / math.tan(fovy / 2)
  return set16(o, t/aspect,0,0,0, 0,t,0,0, 0,0,(f+n)/(n-f),2*f*n/(n-f), 0,0,-1,0)
end
local function lookAt(o, ex, ey, ez, tx, ty, tz)
  local zx, zy, zz = ex - tx, ey - ty, ez - tz
  local l = math.sqrt(zx*zx + zy*zy + zz*zz); zx, zy, zz = zx/l, zy/l, zz/l
  local xx, xy, xz = -zy, zx, 0                       -- cross((0,0,1), z)
  l = math.sqrt(xx*xx + xy*xy); xx, xy = xx/l, xy/l
  local yx, yy, yz = zy*xz - zz*xy, zz*xx - zx*xz, zx*xy - zy*xx
  return set16(o, xx,xy,xz,-(xx*ex+xy*ey+xz*ez), yx,yy,yz,-(yx*ex+yy*ey+yz*ez),
                  zx,zy,zz,-(zx*ex+zy*ey+zz*ez), 0,0,0,1)
end

-- ---------------------------------------------------------------- GPU
local SHADER = [[
varying vec3 v_n; varying vec3 v_w;
#ifdef VERTEX
uniform mat4 u_mvp; uniform mat4 u_model; uniform float u_flip;
attribute vec3 VertexNormal;
vec4 position(mat4 tp, vec4 vp) {
  v_n = normalize((u_model * vec4(VertexNormal, 0.0)).xyz);
  v_w = (u_model * vec4(vp.xyz, 1.0)).xyz;
  vec4 p = u_mvp * vec4(vp.xyz, 1.0); p.y *= u_flip; return p;
}
#endif
#ifdef PIXEL
uniform vec3 u_key; uniform vec3 u_fill; uniform vec3 u_rim; uniform vec3 u_eye;
uniform float u_textured; uniform float u_pageLines; uniform Image u_grain;
vec4 effect(vec4 c, Image tex, vec2 uv, vec2 sc) {
  vec3 base = u_textured > 0.5 ? Texel(tex, uv).rgb : c.rgb;
  if (u_pageLines > 0.5) base *= mix(0.86, 1.0, 0.5 + 0.5 * sin(v_w.y * 2600.0));
  float g = Texel(u_grain, fract(v_w.xz * 37.0 + v_w.y * 11.0)).r;
  vec3 n = normalize(v_n + (g - 0.5) * 0.05);
  // two-sided paper: light whichever side faces the eye (the cover's
  // endpaper when it opens), independent of winding or the canvas Y flip
  if (dot(n, u_eye - v_w) < 0.0) n = -n;
  float d = 0.55 * max(dot(n, u_key), 0.0) + 0.18 * max(dot(n, u_fill), 0.0)
          + 0.12 * max(dot(n, u_rim), 0.0) + 0.30;
  vec3 h = normalize(u_key + normalize(u_eye - v_w));
  float spec = pow(max(dot(n, h), 0.0), 14.0) * 0.08;   // satin, roughness ~0.62
  return vec4(base * d + spec, 1.0);
}
#endif
]]

local FORMAT = { { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 },
                 { "VertexNormal", "float", 3 }, { "VertexColor", "float", 4 } }

local function norm3(x, y, z) local l = math.sqrt(x*x + y*y + z*z) return { x/l, y/l, z/l } end

-- opts: { read = function(rel) -> bytes (default: the adventure_red cache),
--         save = decoded save table or nil }
function Volume.new(opts)
  local self = Volume.newState()
  self.read = opts and opts.read or Art.cacheReader("adventure_red")
  self.save = opts and opts.save
  self.M = { proj = m4(), view = m4(), vp = m4(), book = m4(), front = m4(),
             mvp = m4(), t1 = m4(), t2 = m4(), t3 = m4(), corner = { 0, 0, 0, 0 } }
  local P = Geo.PARAMS
  self.eye = { P.width / 2, -math.cos(Volume.CAM_EL) * Volume.CAM_DIST,
               P.height / 2 + math.sin(Volume.CAM_EL) * Volume.CAM_DIST }
  return self
end

-- the ROM pieces are in the cache.  GPU support is decided on first draw:
-- if building the 3D path throws, the volume uses the flat cover instead.
function Volume:available()
  if self._available == nil then
    local pieces = Art.loadPieces(self.read)
    self.pieces = pieces
    self._available = pieces ~= nil
  end
  return self._available
end

function Volume:setSave(save)
  self.save = save
  local label = Art.labelForSave(save)
  if label ~= self.label then self.label, self.art, self.dirty = label, nil, true end
end

function Volume:_build()
  if self.meshes then return end
  local parts = Geo.buildParts(Geo.PARAMS)
  local shader = love.graphics.newShader(SHADER)
  local function mesh(tris) return love.graphics.newMesh(FORMAT, tris, "triangles", "static") end
  local meshes = { backArt = mesh(parts.backArt), frontArt = mesh(parts.frontArt),
    backSolid = mesh(parts.backSolid), frontSolid = mesh(parts.frontSolid),
    pages = mesh(parts.pages), firstPage = mesh(parts.firstPage) }
  local gd = love.image.newImageData(64, 64)
  for y = 0, 63 do for x = 0, 63 do
    local v = love.math.noise(x / 6, y / 6) gd:setPixel(x, y, v, v, v, 1)
  end end
  local grain = love.graphics.newImage(gd); grain:setWrap("repeat", "repeat")
  local P = Geo.PARAMS
  local cx, cz = P.width / 2, P.height / 2
  self.lights = { key = norm3(1.6 - cx, -2.6, 2.25 - cz), fill = norm3(-1.6 - cx, -2.2, 0.9 - cz),
                  rim = norm3(0.4 - cx, 2.0, 2.7 - cz) }
  self.parts, self.shader, self.grain, self.meshes = parts, shader, grain, meshes
end

-- composes the printed art once per label; textures go onto the meshes when
-- the 3D path is up (the flat fallback only needs art.front)
function Volume:_ensureArtSafe()
  if not self.art then
    self.label = self.label or Art.labelForSave(self.save)
    self.art = Art.compose(self.pieces, self.label)
    self.textured = false
  end
  if self.meshes and not self.textured then
    self.meshes.backArt:setTexture(self.art.jacket)
    self.meshes.frontArt:setTexture(self.art.jacket)
    self.meshes.firstPage:setTexture(self.art.firstPage)
    self.textured, self.dirty = true, true
  end
end

function Volume:_ensureCanvas(w, h, dpi)
  local key = self:_canvasKey(w, h, dpi)
  if self.canvasKey == key then return end
  if self.canvas then self.canvas:release() end
  self.canvas = love.graphics.newCanvas(w, h, { msaa = 4, dpiscale = dpi })
  self.canvasKey, self.dirty = key, true
end

local function easeOut(t) return 1 - (1 - t) * (1 - t) * (1 - t) end

function Volume:_pose(mx, my)
  local yaw = math.rad(Volume.SWAY_DEG) * math.sin(2 * math.pi * self.t / Volume.SWAY_PERIOD)
  local pitch = math.rad(1.5) * math.sin(2 * math.pi * self.t / (Volume.SWAY_PERIOD * 1.7))
  local hv = self.hover
  yaw = yaw * (1 - hv) + hv * math.rad(Volume.HOVER_YAW) * (mx or 0)
  pitch = pitch * (1 - hv) + hv * math.rad(-Volume.HOVER_PITCH) * (my or 0)
  local open = 0
  if self.phase ~= "idle" then
    open = math.rad(Volume.OPEN_DEG) * easeOut(math.min(1, self.openT / Volume.OPEN_TIME))
  end
  return yaw, pitch, open
end

function Volume:_matrices(aspect, yaw, pitch, open)
  local M, P = self.M, Geo.PARAMS
  local W, H = P.width, P.height
  local tx, tz = W / 2, H / 2
  persp(M.proj, Volume.FOVY, aspect, 0.1, 20)
  lookAt(M.view, self.eye[1], self.eye[2], self.eye[3], tx, 0, tz)
  mul(M.vp, M.proj, M.view)
  -- book = T(W/2) Rx(pitch) Rz(yaw) T(-W/2): turn about its own centre
  mul(M.t1, trans(M.t2, W / 2, 0, 0), rotX(M.t3, pitch))
  mul(M.t2, M.t1, rotZ(M.t3, yaw))
  mul(M.book, M.t2, trans(M.t3, -W / 2, 0, 0))
  local hx, hy = self.parts.hinge[1], self.parts.hinge[2]
  mul(M.t1, M.book, trans(M.t2, hx, hy, 0))
  mul(M.front, M.t1, rotZ(M.t3, -open))
end

function Volume:_send(model)
  local M, sh = self.M, self.shader
  mul(M.mvp, M.vp, model)
  sh:send("u_mvp", "row", M.mvp)
  sh:send("u_model", "row", model)
end

function Volume:_render(yaw, pitch, open)
  local lg, me, sh = love.graphics, self.meshes, self.shader
  local cw, ch = self.canvas:getDimensions()
  self:_matrices(cw / ch, yaw, pitch, open)
  lg.push("all")
  -- vertex colours (endpaper, page block, rims) are multiplied by the
  -- current colour: whatever the launcher set last must not tint the book
  lg.setColor(1, 1, 1, 1)
  -- the launcher clips its scrolling panel; that scissor (in screen space)
  -- must not clip this offscreen pass, nor any transform/stencil leak in
  lg.setScissor()
  lg.origin()
  lg.setCanvas({ self.canvas, depth = true })
  lg.clear(0, 0, 0, 0, true, true)
  lg.setDepthMode("lequal", true)
  lg.setShader(sh)
  sh:send("u_flip", Volume.FLIP_Y)
  sh:send("u_key", self.lights.key); sh:send("u_fill", self.lights.fill)
  sh:send("u_rim", self.lights.rim); sh:send("u_eye", self.eye)
  sh:send("u_grain", self.grain)
  sh:send("u_pageLines", 0)
  sh:send("u_textured", 1)
  self:_send(self.M.book); lg.draw(me.backArt); lg.draw(me.firstPage)
  self:_send(self.M.front); lg.draw(me.frontArt)
  sh:send("u_textured", 0)
  self:_send(self.M.book); lg.draw(me.backSolid)
  sh:send("u_pageLines", 1); lg.draw(me.pages); sh:send("u_pageLines", 0)
  self:_send(self.M.front); lg.draw(me.frontSolid)
  -- switch away explicitly: that is what resolves the multisampled canvas;
  -- restoring the launcher's state through pop() alone left it unresolved
  lg.setCanvas()
  lg.pop()
end

-- on-screen rect of the closed book's bounding box (the click area)
function Volume:_hitRect(x, y, w, h)
  local M, b, c = self.M, self.parts.bbox, self.M.corner
  mul(M.mvp, M.vp, M.book)
  local m = M.mvp
  local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
  for i = 0, 7 do
    local px = (i % 2 == 0) and b[1] or b[2]
    local py = (math.floor(i / 2) % 2 == 0) and b[3] or b[4]
    local pz = (i < 4) and b[5] or b[6]
    for r = 0, 3 do c[r + 1] = m[r*4+1]*px + m[r*4+2]*py + m[r*4+3]*pz + m[r*4+4] end
    local sx = x + (c[1] / c[4] * 0.5 + 0.5) * w
    local sy = y + (0.5 - c[2] / c[4] * 0.5) * h
    if sx < x0 then x0 = sx end; if sx > x1 then x1 = sx end
    if sy < y0 then y0 = sy end; if sy > y1 then y1 = sy end
  end
  local r = self.rect
  r.x, r.y, r.width, r.height = x0, y0, x1 - x0, y1 - y0
  return r
end

-- The book's on-screen box inside an area: a 3:4 canvas, centred, capped
-- at MAX_CANVAS_H device pixels.
function Volume:_box(x, y, w, h)
  local dpi = love.graphics.getDPIScale and love.graphics.getDPIScale() or 1
  local bh = math.min(h, Volume.MAX_CANVAS_H / dpi)
  local bw = math.min(w, bh * Volume.BOOK_ASPECT)
  bh = bw / Volume.BOOK_ASPECT
  return x + (w - bw) / 2, y + (h - bh) / 2, bw, bh, dpi
end

-- PREPARE: advance the animation and render the 3D pass into the book's own
-- canvas.  The launcher calls this from update(), where no panel scissor,
-- stencil or transform is active -- rendering mid-draw and restoring the
-- panel's scissor afterwards re-applied it in the wrong orientation and
-- blanked everything below the book.  w,h: the area the book will fill.
function Volume:prepare(w, h, hover, mx, my)
  local focused = not (love.window and love.window.hasFocus) or love.window.hasFocus()
  local dt = love.timer and love.timer.getDelta() or 1 / 60
  self:update(dt, focused, hover)
  local target = hover and 1 or 0
  self.hover = self.hover + (target - self.hover) * math.min(1, dt / Volume.HOVER_EASE)
  if not self.meshes and not self.fallback then
    local ok, err = pcall(self._build, self)
    if not ok then
      self.fallback = true
      require("src.core.Logger").warn("adventure red volume: no 3D (%s), flat cover", tostring(err))
    end
  end
  self:_ensureArtSafe()
  if self.fallback then return end
  local _, _, bw, bh, dpi = self:_box(0, 0, w, h)
  self:_ensureCanvas(math.floor(bw), math.floor(bh), dpi)
  if not self.frozen or self.dirty then
    local t0 = love.timer.getTime()
    self:_render(self:_pose(mx, my))
    self:_recordDrawMs((love.timer.getTime() - t0) * 1000)
    self.dirty = false
  end
end

-- BLIT: draw the last prepared frame into (x,y,w,h); no 3D work here.
-- Returns the click rect (a reused table; empty until something is drawn).
function Volume:blit(x, y, w, h)
  local lg = love.graphics
  local r = self.rect
  local bx, by, bw, bh = self:_box(x, y, w, h)
  if self.fallback and self.art then
    lg.setColor(0, 0, 0, 0.35)
    lg.ellipse("fill", bx + bw / 2, by + bh * 0.9, bw * 0.34, bh * 0.025)
    lg.setColor(1, 1, 1, 1)
    local fw, fh = self.art.front:getDimensions()
    local s = math.min(bw / fw, bh / fh) * 0.82
    local fx, fy = bx + (bw - fw * s) / 2, by + (bh - fh * s) / 2
    lg.draw(self.art.front, fx, fy, 0, s, s)
    r.x, r.y, r.width, r.height = fx, fy, fw * s, fh * s
    return r
  end
  if not (self.canvas and self.parts) then
    r.x, r.y, r.width, r.height = x, y, 0, 0
    return r
  end
  -- soft contact shadow under the book
  lg.setColor(0, 0, 0, 0.35)
  lg.ellipse("fill", bx + bw / 2, by + bh * 0.9, bw * 0.34, bh * 0.025)
  lg.setColor(1, 1, 1, 1)
  local cw, ch = self.canvas:getDimensions()
  lg.draw(self.canvas, bx, by, 0, bw / cw, bh / ch)
  return self:_hitRect(bx, by, bw, bh)
end

-- prepare + blit in one call (the standalone preview app; the launcher uses
-- the two halves separately)
function Volume:draw(x, y, w, h, hover, mx, my)
  self:prepare(w, h, hover, mx, my)
  return self:blit(x, y, w, h)
end

function Volume:release()
  for _, m in pairs(self.meshes or {}) do m:release() end
  for _, c in pairs(self.art or {}) do c:release() end
  if self.canvas then self.canvas:release() end
  if self.shader then self.shader:release() end
  if self.grain then self.grain:release() end
  self.meshes, self.art, self.canvas, self.shader, self.grain = nil, nil, nil, nil, nil
  self.canvasKey, self.textured = nil, false
end

return Volume
