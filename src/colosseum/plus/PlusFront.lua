-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ round 8 (user feedback 2026-12-16): a COLOSSEUM+ run starts with the GAME'S OWN FRONT END
-- (front/FrontEnd: the boot logos, the title, PRESS START, the top menu) as vanilla does, instead of
-- dropping straight into the field (front/FrontBoot lets a + host through when `session.front` is set;
-- the launcher's developer "START AT PHENAC" still skips it). The save files the top menu reads and writes
-- are already the + slot's (PlusSave's redirect).
-- cptitle1 (user 2026-12-27: "add heart of orre to the title screen ... replace the pokemon colloseum logo with it and
-- maybe update it to fit the game better"): in a + run ONLY the title shows the HEART OF ORRE logo (the repo's own art,
-- assets/logo/colosseum_plus/heart_of_orre_logo.png) where the disc's logo was. The disc scene logo_demo stays the
-- backdrop; its logo quads (materials 38..41: the POKeMON / COLOSSEUM pictures and their two additive glow copies, found
-- by hiding each of the scene's 41 parts in the real app, kit cplus/title1) are left out of the draw for that frame only
-- (the mesh's part list is swapped back right after - the shared model is never changed). The new logo arrives on
-- clip 1's logo beat (frames BEAT.from..BEAT.land: scale + fade in, a warm flash on landing, a light sweep across it),
-- then idles (a slow sweep every IDLE_EVERY frames, the gems' soft pulse). A / START during the logo animation -> the
-- game's own skip (phase 4 -> the loop) shows it settled. The scene gets a warm grade + vignette toward the logo's
-- gold / crimson; a small ALPHA tag sits under the logo. The vs pictures, PRESS START and the copyright line are drawn
-- after it (the logo sits above PRESS START at every aspect). The old gold "+" is gone. The vanilla title is untouched.

local M = {}
M.stats = { titles = 0, hidden = 0, logos = 0 } -- cptitle1 (was { titles = 0 })
M.LOGO_PATH = "assets/logo/colosseum_plus/heart_of_orre_logo.png" -- cptitle1
M.LOGO_MATS = { [38] = true, [39] = true, [40] = true, [41] = true } -- cptitle1: logo_demo's logo quads (1-based materials)
M.BEAT = { from = 84, land = 108, shine = 150 } -- cptitle1: clip 1 frames (the disc logo flies in ~85..120)
M.IDLE_EVERY, M.IDLE_LEN = 300, 54 -- cptitle1: the idle sweep (frames of the loop camera's clock)
M.LAYOUT = { h = 0.52, top = 0.03, maxW = 0.9, pressTop = 278 } -- cptitle1: of the view; pressTop in the 640 x 480 UI
M.GRADE = { 1.0, 0.91, 0.80 } -- cptitle1: the warm multiply over the scene
M.VIGNETTE = { 0.16, 0.04, 0.02, 0.5 } -- cptitle1: dark crimson edges
M.ALPHA_TAG = "ALPHA" -- cptitle1 (nil = no tag)

function M.wants(req) return not (req and req.start == "phenac") end

-- cptitle1: is this front end a + run's?
function M.isPlus(fe)
  local okB, Boot = pcall(require, "src.colosseum.plus.PlusBoot")
  local s = okB and Boot.active
  return (s and fe and fe.host and fe.host.plus == s) and true or false
end

-- cptitle1: the scene's parts without the logo quads (cached per part list); nil when nothing to hide
function M.keepParts(mesh)
  if not (mesh and mesh.parts and mesh.info and mesh.info.materials) then return nil end
  local c = mesh._cpt1
  if c and c.src == mesh.parts and c.n == #mesh.parts then return c.keep, c.hid end
  local firsts = {}
  for k in pairs(M.LOGO_MATS) do local mat = mesh.info.materials[k]; if mat then firsts[mat.first + 1] = true end end
  local keep, hid = {}, 0
  for _, p in ipairs(mesh.parts) do if firsts[p.first] then hid = hid + 1 else keep[#keep + 1] = p end end
  mesh._cpt1 = { src = mesh.parts, n = #mesh.parts, keep = keep, hid = hid }
  return keep, hid
end

-- cptitle1: the logo's animation state from the title's own state (pure: no love.*)
--   reveal 0..1, flash 0..1, shine = sweep position 0..1 (nil = none), settled
function M.anim(st)
  st = st or {}
  local s = st.logo
  local B = M.BEAT
  if st.phase == 0 and s and s.a and s.clipIx == 1 then
    local f = s.a.frame or 0
    local reveal = math.max(0, math.min(1, (f - B.from) / (B.land - B.from)))
    local flash = f >= B.land and math.max(0, 1 - (f - B.land) / 16) or 0
    local shine = (f >= B.land and f <= B.shine) and (f - B.land) / (B.shine - B.land) or nil
    return { reveal = reveal, flash = flash, shine = shine, settled = false }
  end
  local t = (st.camT or 0) % M.IDLE_EVERY
  local shine = (st.phase or 0) >= 30 and t < M.IDLE_LEN and t / M.IDLE_LEN or nil
  return { reveal = 1, flash = 0, shine = shine, settled = true }
end

-- cptitle1: where the logo goes in a view (x, y, w, h): above PRESS START, centred, inside the width
function M.box(v, iw, ih)
  local Lo = M.LAYOUT
  local s = math.min(v.w / 640, v.h / 480)
  local oy = v.y + (v.h - 480 * s) / 2
  local top, bottom = v.y + v.h * Lo.top, oy + Lo.pressTop * s
  local h = math.min(v.h * Lo.h, bottom - top)
  local w = h * iw / ih
  if w > v.w * Lo.maxW then w = v.w * Lo.maxW; h = w * ih / iw end
  return v.x + v.w / 2, top + (bottom - top) / 2, w, h
end

local function radial(edge)
  local d = love.image.newImageData(64, 64)
  d:mapPixel(function(x, y)
    local dx, dy = (x + 0.5) / 32 - 1, (y + 0.5) / 32 - 1
    local r = math.min(1, math.sqrt(dx * dx + dy * dy))
    local a = edge and math.min(1, math.max(0, (r - 0.45) / 0.55)) ^ 1.6 or (1 - r) ^ 2
    return 1, 1, 1, a
  end)
  local im = love.graphics.newImage(d)
  im:setFilter("linear", "linear")
  return im
end

local SHINE_SRC = [[
extern number shinePos;
extern number shineAmt;
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc) {
  vec4 c = Texel(tex, uv) * color;
  number d = (uv.x * 0.8 + uv.y * 0.45) - shinePos;
  number b = exp(-d * d * 140.0) * shineAmt;
  c.rgb += vec3(1.0, 0.93, 0.72) * b * c.a;
  return c;
}
]]

-- cptitle1: the art, loaded once (false = failed: the title then just leaves the disc logo hidden)
function M.art()
  if M._art ~= nil then return M._art or nil end
  local ok, img = pcall(love.graphics.newImage, M.LOGO_PATH, { mipmaps = true })
  if not ok or not img then M._art = false; return nil end
  pcall(function() img:setFilter("linear", "linear"); img:setMipmapFilter("linear") end)
  local okS, sh = pcall(love.graphics.newShader, SHINE_SRC)
  M._art = { logo = img, shader = okS and sh or nil, glow = radial(false), edge = radial(true), fonts = {} }
  return M._art
end

-- cptitle1: the warm grade + vignette over the 3D scene (under the logo and the 2D windows)
function M.drawGrade(v)
  local A = M.art()
  local g = love.graphics
  g.setBlendMode("multiply", "premultiplied")
  g.setColor(M.GRADE[1], M.GRADE[2], M.GRADE[3], 1)
  g.rectangle("fill", v.x, v.y, v.w, v.h)
  g.setBlendMode("alpha")
  if A then
    local c = M.VIGNETTE
    g.setColor(c[1], c[2], c[3], c[4])
    local e = math.max(v.w, v.h) * 1.15
    g.draw(A.edge, v.x + v.w / 2, v.y + v.h / 2, 0, e / 64, e / 64 * (v.h / v.w) * 1.3, 32, 32)
  end
  g.setColor(1, 1, 1, 1)
end

-- cptitle1: the logo at its animation state k (M.anim) in view v
function M.drawLogo(v, k, time)
  local A = M.art()
  if not A then return false end
  local g = love.graphics
  local iw, ih = A.logo:getWidth(), A.logo:getHeight()
  local cx, cy, w, h = M.box(v, iw, ih)
  local t = k.reveal or 1
  if t <= 0 then return false end
  local e = 1 - (1 - t) ^ 3
  local sc = (1 + 1.3 * (1 - e)) * w / iw
  local al = math.min(1, t * 1.5)
  local pulse = 0.5 + 0.5 * math.sin((time or 0) * 2.2)
  -- the warm glow behind it
  g.setBlendMode("add")
  g.setColor(1, 0.62, 0.25, al * (0.22 + 0.06 * pulse + 0.3 * (k.flash or 0)))
  g.draw(A.glow, cx, cy, 0, w * 1.9 / 64, h * 1.5 / 64, 32, 32)
  g.setBlendMode("alpha")
  -- the logo (the light sweep in its shader)
  if A.shader then
    g.setShader(A.shader)
    A.shader:send("shinePos", k.shine and (-0.25 + 1.75 * k.shine) or -9)
    A.shader:send("shineAmt", k.shine and 0.85 or 0)
  end
  g.setColor(1, 1, 1, al)
  g.draw(A.logo, cx, cy, 0, sc, sc, iw / 2, ih / 2)
  g.setShader()
  -- the landing flash: the logo added once more, warm
  if (k.flash or 0) > 0 then
    g.setBlendMode("add")
    g.setColor(1, 0.85, 0.55, 0.75 * k.flash)
    g.draw(A.logo, cx, cy, 0, sc, sc, iw / 2, ih / 2)
    g.setBlendMode("alpha")
  end
  -- the gems' soft pulse (top / middle / bottom gem, as fractions of the art)
  if k.settled or t >= 1 then
    g.setBlendMode("add")
    for _, gp in ipairs({ { 0.5, 0.105, 0.13 }, { 0.5, 0.465, 0.06 }, { 0.5, 0.645, 0.12 } }) do
      local r = w * gp[3] * (1 + 0.15 * pulse)
      g.setColor(1, 0.16, 0.12, 0.28 + 0.22 * pulse)
      g.draw(A.glow, cx + (gp[1] - 0.5) * w, cy + (gp[2] - 0.5) * h, 0, r * 2 / 64, r * 2 / 64, 32, 32)
    end
    g.setBlendMode("alpha")
  end
  -- the ALPHA tag under the logo's right wing
  if M.ALPHA_TAG and t >= 1 then
    local fs = math.max(8, math.floor(h * 0.042))
    local f = A.fonts[fs]
    if not f then f = love.graphics.newFont(fs); A.fonts[fs] = f end
    local tw, th = f:getWidth(M.ALPHA_TAG), f:getHeight()
    local px, py = cx + w * 0.30, cy + h * 0.36
    g.setColor(0.10, 0.03, 0.02, 0.82)
    g.rectangle("fill", px - tw / 2 - fs * 0.5, py - th / 2 - 1, tw + fs, th + 2, th * 0.3, th * 0.3)
    g.setColor(0.86, 0.66, 0.30, 0.95)
    g.setLineWidth(math.max(1, fs * 0.08))
    g.rectangle("line", px - tw / 2 - fs * 0.5, py - th / 2 - 1, tw + fs, th + 2, th * 0.3, th * 0.3)
    local of = g.getFont()
    g.setFont(f)
    g.print(M.ALPHA_TAG, math.floor(px - tw / 2), math.floor(py - th / 2))
    g.setFont(of)
  end
  g.setColor(1, 1, 1, 1)
  M.stats.logos = M.stats.logos + 1
  return true
end

-- the top menu's save files stay inside the + slot: FrontEnd lists the save-dir ROOT (getDirectoryItems is not
-- one of PlusSave's mapped calls) and NEW GAME copies into colosseum_front1/prev (a path PlusSave leaves alone),
-- which would have touched the vanilla run's backup - in a + run both work inside the slot folder instead
local function slotDir()
  local okS, Save = pcall(require, "src.colosseum.plus.PlusSave")
  return okS and Save.activeDir() or nil
end

function M.install(session)
  local ok, FE = pcall(require, "src.colosseum.front.FrontEnd")
  if not ok or type(FE) ~= "table" or FE._plusTitle then return false end
  FE._plusTitle = true
  local oRun, oNew = FE.runFiles, FE.newGameFiles
  function FE.runFiles()
    local dir = slotDir()
    if not dir then return oRun() end
    local out = {}
    for _, n in ipairs(love.filesystem.getDirectoryItems(dir) or {}) do
      local stem = n:match("^(colosseum_[%w_]+)%.lua$")
      if stem and not FE.KEEP[stem] and not stem:match("^colosseum_front") then out[#out + 1] = n end
    end
    table.sort(out)
    return out
  end
  function FE.newGameFiles()
    local dir = slotDir()
    if not dir then return oNew() end
    local fs = love.filesystem
    local prev = dir .. "/front_prev"
    fs.createDirectory(prev)
    for _, n in ipairs(fs.getDirectoryItems(prev) or {}) do fs.remove(prev .. "/" .. n) end
    local moved = 0
    for _, n in ipairs(FE.runFiles()) do
      local data = fs.read(n) -- (mapped: the slot's file)
      if data and fs.write(prev .. "/" .. n, data) then fs.remove(n); moved = moved + 1 end
    end
    pcall(require("src.colosseum.front.Name60").commit, FE) -- myname2: the typed name, into this slot
    return moved
  end
  -- cptitle1: the title's 3D scene in a + run: the disc logo's parts left out, then the grade and the HEART OF ORRE
  -- logo, before drawTitle draws the windows (vs pictures, copyright, PRESS START) over it (was: a "+" after drawTitle)
  local oScene = FE.drawScene
  function FE:drawScene(s, camId, camFrame, L)
    local st = self.st
    if not (self.state == "title" and st and s == st.logo and M.isPlus(self)) then return oScene(self, s, camId, camFrame, L) end
    M.stats.titles = M.stats.titles + 1
    local mesh = s and s.m and s.m.mesh
    local keep, hid = M.keepParts(mesh)
    local r
    if keep and hid > 0 then
      local all = mesh.parts
      mesh.parts = keep
      local ok, e = pcall(oScene, self, s, camId, camFrame, L)
      mesh.parts = all
      M.stats.hidden = hid
      if not ok then error(e, 0) end
    else
      r = oScene(self, s, camId, camFrame, L)
    end
    local v = L and L.view or { x = 0, y = 0, w = love.graphics.getWidth(), h = love.graphics.getHeight() }
    love.graphics.push("all")
    love.graphics.origin()
    pcall(M.drawGrade, v)
    pcall(M.drawLogo, v, M.anim(st), (st.camT or 0) / 60)
    love.graphics.pop()
    return r
  end
  return true
end

return M
