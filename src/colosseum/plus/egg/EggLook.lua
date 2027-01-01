-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- EGGS (tag "-- eg1"; user 2026-12-31: "Make the eggs look like the element type of the pokemon inside it in the summary and menu
-- and hatching screen"): one egg model (data/models/lib_egg_eg1.glb) and a painted shell a type (data/textures/egg_<type>_eg1.png),
-- all original. Two types: the first type's shell with a band of the second's. It hints at the type; no text ever says it.
--   M.of(f, m)        the shell of a party record: { a, b, key } (unknown species: the plain one)
--   M.picture(...)    the egg in a menu (party, PC): kept, drawn again now and then
--   M.live(...)       a moving egg (summary, hatching): yaw / roll / cracks / the pieces flying off
--   M.draw(...)       in the field's 3D pass (Wes's arms, the day-care's yard, other players)
-- The model's parts take the shell's picture right before each draw; nothing is made per frame.
local M = {}
M.stats = { shells = 0, pictures = 0, draws = 0, err = nil }
M.DIR = "src/colosseum/plus/data/textures/"
M.NAMES = { [0] = "normal", "fighting", "flying", "poison", "ground", "rock", "bug", "ghost", "steel", nil, "fire", "water", "grass", "electric", "psychic", "ice", "dragon", "dark" }
M.GLOW = { normal = { 1, 0.93, 0.70 }, fighting = { 1, 0.55, 0.32 }, flying = { 0.72, 0.88, 1 }, poison = { 0.98, 0.52, 1 }, ground = { 1, 0.80, 0.42 }, rock = { 1, 0.84, 0.56 },
  bug = { 0.86, 1, 0.36 }, ghost = { 0.78, 0.62, 1 }, steel = { 0.80, 0.94, 1 }, fire = { 1, 0.58, 0.18 }, water = { 0.42, 0.82, 1 }, grass = { 0.60, 1, 0.42 }, electric = { 1, 0.95, 0.35 },
  psychic = { 1, 0.56, 0.82 }, ice = { 0.72, 0.97, 1 }, dragon = { 0.52, 0.66, 1 }, dark = { 1, 0.34, 0.32 } }
M.PIECES = 11 -- six over the crack, five under it
local sin, cos, pi, max, min, floor = math.sin, math.cos, math.pi, math.max, math.min, math.floor
local function MM() return require("src.colosseum.render.ModelMesh") end

-- ---- which shell --------------------------------------------------------------------------------------------------------------
M.sets = {}
function M.set(a, b)
  if not M.GLOW[a] then a = "normal" end
  if not M.GLOW[b] or b == a then b = nil end
  local key = a .. (b and "+" .. b or "")
  local s = M.sets[key]
  if not s then s = { a = a, b = b, key = key, img = {} }; M.sets[key] = s end
  return s
end
function M.byNumbers(t1, t2) return M.set(M.NAMES[tonumber(t1) or -1], M.NAMES[tonumber(t2) or -1]) end
local bySpecies = setmetatable({}, { __mode = "k" })
function M.of(f, m)
  local sp = type(m) == "table" and tonumber(m.species) or nil
  local c = f and bySpecies[f]
  if f and not c then c = {}; bySpecies[f] = c end
  local s = c and sp and c[sp]
  if s then return s end
  local t
  if f and sp then local ok, r = pcall(function() return require("src.colosseum.plus.puzzle.TypePuzzle").speciesTypes(f, sp) end); t = ok and type(r) == "table" and r or nil end
  s = t and M.byNumbers(t[1], t[2]) or M.set("normal")
  if t then c[sp] = s end
  return s
end

-- ---- the shells' pictures -----------------------------------------------------------------------------------------------------
local files = {}
local function file(name)
  local v = files[name]
  if v == nil then
    local ok, i = pcall(love.graphics.newImage, M.DIR .. "egg_" .. name .. "_eg1.png", { mipmaps = true })
    if ok and i then i:setFilter("linear", "linear"); pcall(i.setWrap, i, "repeat", "clamp") else M.stats.err = tostring(i) end
    v = ok and i or false
    files[name] = v
  end
  return v or nil
end
local SHADER = [[
extern Image second; extern Image marks; extern float band; extern float open; extern vec3 glow;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
  vec3 c = Texel(tex, uv).rgb; vec3 m = Texel(marks, uv).rgb;
  if (band > 0.5) { c = mix(c, Texel(second, uv).rgb, smoothstep(0.47, 0.53, m.r)); c = mix(c, vec3(0.98, 0.93, 0.80), 1.0 - smoothstep(0.08, 0.14, abs(m.r - 0.5))); }
  if (open > 0.0) {
    float w = clamp((open - 1.0 + m.g) * 2.4, 0.0, 1.0); float in1 = 1.0 - 0.34 * w; float out1 = 1.0 - 0.30 * w - 0.22 * min(1.0, w * 4.0);
    float a = smoothstep(in1, in1 + 0.12, m.b) * min(1.0, w * 5.0); float e = smoothstep(out1, out1 + 0.12, m.b) * min(1.0, w * 5.0);
    c = mix(c, c * 0.30, e * (1.0 - a) * 0.85); c += glow * m.b * m.b * w * 0.42; c = mix(c, mix(glow, vec3(1.0), smoothstep(in1 + 0.05, 1.0, m.b) * 0.8), a);
  }
  return vec4(min(c, vec3(1.0)), 1.0);
}]]
-- the picture of a shell; stage 0 = whole, 1..3 = the cracks further open
M.OPEN = { [0] = 0, 0.34, 0.62, 0.90 }
-- eyes (a ghost's shell): nil = open, "half", "shut"
function M.image(s, stage, eyes)
  stage = stage or 0
  local slot = eyes or stage
  local v = s.img[slot]
  if v ~= nil then return v or nil end
  local base = eyes and file(s.a .. "_" .. eyes) or file(s.a) or file("normal")
  s.img[slot] = base or false
  if not base or (not s.b and stage == 0) then return base end
  local ok, e = pcall(function()
    local g = love.graphics
    local w, h = base:getDimensions()
    local k = stage > 0 and 2 or 1 -- (the cracks finer than the paint)
    M.shader = M.shader or g.newShader(SHADER)
    local cv = g.newCanvas(w * k, h * k, { dpiscale = 1, msaa = 0 })
    g.push("all"); g.origin(); g.setScissor(); g.setCanvas(cv); g.clear(0, 0, 0, 1); g.setBlendMode("none"); g.setColor(1, 1, 1, 1); g.setShader(M.shader)
    M.shader:send("second", s.b and file(s.b) or base); M.shader:send("marks", file("mask")); M.shader:send("band", s.b and file(s.b) and 1 or 0)
    M.shader:send("open", M.OPEN[stage]); M.shader:send("glow", M.GLOW[s.a])
    g.draw(base, 0, 0, 0, k, k)
    g.setCanvas(); g.pop()
    local img = g.newImage(cv:newImageData(), { mipmaps = true })
    img:setFilter("linear", "linear"); pcall(img.setWrap, img, "repeat", "clamp")
    cv:release()
    s.img[slot] = img
    M.stats.shells = M.stats.shells + 1
  end)
  if not ok then M.stats.err = tostring(e); pcall(function() love.graphics.setCanvas(); love.graphics.setShader() end) end
  return s.img[slot] or nil
end
-- a little life of its own: a ghost's eyes close slowly now and then, a fire egg glows, an electric one flashes -> eyes, brightness
function M.life(s, t)
  if s.a == "ghost" then
    local u = t % 5.6
    return u > 5.30 and "half" or u > 4.75 and "shut" or u > 4.45 and "half" or nil, 1
  elseif s.a == "fire" then return nil, 1.05 + 0.09 * sin(t * 2.1) + 0.03 * sin(t * 7.3)
  elseif s.a == "electric" then local u = t % 3.7; return nil, (u < 0.07 or u > 0.15 and u < 0.20) and 1.45 or 1 end
  return nil, 1
end

-- ---- the model ------------------------------------------------------------------------------------------------------------------
local cache = setmetatable({}, { __mode = "k" }) -- the field -> { models, whole, shards }
function M.content()
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  local s = B and B.active
  return s and s.watcher and s.watcher.content or nil
end
function M.model(f, id)
  local c = cache[f]
  if not c or c.models ~= f.models or not f.models then f.models = f.models or {}; c = { models = f.models }; cache[f] = c end
  if c[id] == nil then
    local ok, m, why = pcall(require("src.colosseum.plus.assets.Pieces").fieldModel, f, "egg1." .. id, 1, M.content())
    if ok and m and m.mesh then c[id] = m else c[id] = false; M.stats.err = "no model " .. id .. ": " .. tostring(ok and why or m) end
  end
  return c[id] or nil
end
local function wear(mesh, img) for _, p in ipairs(mesh.parts) do p.image = img; p.translucent = false end end

-- ---- in a room's 3D pass: W = the egg's own matrix (1 unit = its height) -------------------------------------------------------
function M.draw(f, s, W, vp, view, opts)
  local m = M.model(f, "whole")
  local eyes, b = M.life(s, love.timer.getTime())
  local img = m and M.image(s, 0, eyes)
  if not img then return false end
  local c = cache[f]
  local a = c.actor
  if not a then a = require("src.colosseum.field.FieldActor").new(m, nil, 0, 0, 0, 0); a.radius = 0; a.world = function(self) return self.W1 end; c.actor = a end
  wear(m.mesh, img)
  a.W1, a.x, a.y, a.z = W, W[4], W[8], W[12]
  love.graphics.setColor(b, b, b, 1)
  a:draw(vp, view, opts)
  love.graphics.setColor(1, 1, 1, 1)
  M.stats.draws = M.stats.draws + 1
  return true
end

-- ---- on a canvas of its own -----------------------------------------------------------------------------------------------------
local LIGHTS = { amb = { 0.44, 0.44, 0.47 }, inf = { { 0, 0, 1, 0.56, 0.55, 0.51 } } }
local IDENT = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }
local function turned(yaw, pitch, roll, x, y, z) -- Rz(roll) Rx(pitch) Ry(yaw), then put at x, y, z
  local ca, sa, cb, sb, cc, sc = cos(yaw), sin(yaw), cos(pitch), sin(pitch), cos(roll), sin(roll)
  local a1, a2, a3, b1, b2, b3, c1, c2, c3 = ca, 0, sa, sb * sa, cb, -sb * ca, -cb * sa, sb, cb * ca
  return { cc * a1 - sc * b1, cc * a2 - sc * b2, cc * a3 - sc * b3, x or 0, sc * a1 + cc * b1, sc * a2 + cc * b2, sc * a3 + cc * b3, y or 0, c1, c2, c3, z or 0, 0, 0, 0, 1 }
end
M.turned = turned
-- where the k-th piece flies: a piece over the crack up and out, one under it out and down
local function piece(k, fly, W)
  local low = k > 6
  local a = low and ((k - 7 + 0.85) / 5 - 0.5) * 2 * pi or ((k - 1 + 0.60) / 6 - 0.5) * 2 * pi
  local dx, dz = sin(a), cos(a)
  local v = 0.85 + 0.25 * sin(k * 2.4)
  local out, up = (low and 0.75 or 1.05) * v * fly, (low and 0.10 or 1.15) * v * fly - 1.55 * fly * fly
  local cx, cy, cz = dx * 0.24, low and -0.24 or 0.22, dz * 0.24
  local R = turned(fly * 2.2 * sin(k * 5.1), fly * 3.4 * cos(k * 3.3), fly * 3.0 * sin(k * 1.7), 0, 0, 0)
  -- about its own middle, then moved
  R[4] = cx + dx * out - (R[1] * cx + R[2] * cy + R[3] * cz)
  R[8] = cy + up - (R[5] * cx + R[6] * cy + R[7] * cz)
  R[12] = cz + dz * out - (R[9] * cx + R[10] * cy + R[11] * cz)
  return MM().mul4(W, R)
end
-- holder keeps the canvas. o = { yaw, pitch, roll, x, y, stage, fly (0 = whole), zoom }
function M.live(f, holder, s, w, h, o)
  local id = o.fly and "shards" or "whole"
  local m = M.model(f, id)
  local eyes, b = nil, 1
  if o.life then eyes, b = M.life(s, love.timer.getTime()) end
  local img = m and M.image(s, o.stage, eyes)
  if not img then return nil end
  local g = love.graphics
  local cv = holder.canvas
  if not cv or cv:getWidth() ~= w or cv:getHeight() ~= h then
    if cv then cv:release() end
    cv = g.newCanvas(w, h, { dpiscale = 1, msaa = 0 }); cv:setFilter("linear", "linear"); holder.canvas = cv
  end
  local mm = MM()
  local dist = 3.4 * (o.zoom or 1)
  local view = mm.lookAt(0, 0.16 * dist, dist, 0, 0, 0)
  local vp = mm.mul4(mm.perspective(math.rad(20), w / h, 0.2, 40), view)
  g.push("all"); g.origin(); g.setScissor(); g.setCanvas({ cv, depth = true }); g.clear(0, 0, 0, 0, true, 1); g.setColor(b, b, b, 1)
  local mesh = m.mesh
  local function one(W)
    local L = LIGHTS.inf[1] -- the light from over the left shoulder, in the egg's own space
    local x, y, z = -0.42, 0.62, 0.66
    L[1], L[2], L[3] = W[1] * x + W[5] * y + W[9] * z, W[2] * x + W[6] * y + W[10] * z, W[3] * x + W[7] * y + W[11] * z
    mesh:draw(mm.mul4(vp, W), { flipY = -1, texMatrix = true, view = mm.mul4(view, W), lights = LIGHTS, noSort = true })
  end
  local W = turned(o.yaw or 0, o.pitch or 0, o.roll or 0, o.x or 0, o.y or 0, 0)
  local ok, e = pcall(function()
    if not o.fly then wear(mesh, img); one(W); return end
    local all, inside = mesh.parts, file("inside")
    local list = {}
    mesh.parts = list
    local okP, eP = pcall(function()
      for k = 1, M.PIECES do
        local p, q = all[2 * k - 1], all[2 * k]
        if p and q then p.image, q.image, p.translucent, q.translucent = img, inside or img, false, false; list[1], list[2] = p, q; one(piece(k, o.fly, W)) end
      end
    end)
    mesh.parts = all
    if not okP then error(eP, 0) end
  end)
  g.setCanvas(); g.pop()
  if not ok then M.stats.err = tostring(e); return nil end
  return cv
end

-- the egg in a menu: kept for each shell and size, drawn again every REDRAW s (a lost canvas mends itself)
M.pics, M.picN, M.REDRAW = {}, 0, 2
function M.picture(f, m, ui, x, y, w, h, a)
  local s = M.of(f, m)
  local k = min(2, ui and ui.s or 1)
  local pw, ph = max(16, floor(w * k + 0.5)), max(16, floor(h * k + 0.5))
  local key = s.key .. ":" .. pw .. "x" .. ph
  local p = M.pics[key]
  local now = love.timer.getTime()
  if not p then
    if M.picN >= 24 then for _, q in pairs(M.pics) do if q.canvas then q.canvas:release() end end; M.pics, M.picN = {}, 0 end
    p = { at = -1e9 }; M.pics[key] = p; M.picN = M.picN + 1
  end
  if now - p.at > M.REDRAW then
    p.at = now
    if not M.live(f, p, s, pw, ph, { yaw = 0.10, roll = -0.10, zoom = 1.0 }) then p.bad = true else p.bad = nil end
  end
  if p.bad or not p.canvas then return false end
  local g = love.graphics
  g.setColor(1, 1, 1, a or 1)
  g.draw(p.canvas, x, y, 0, w / pw, h / ph)
  g.setColor(1, 1, 1, 1)
  M.stats.pictures = M.stats.pictures + 1
  return true
end

return M
