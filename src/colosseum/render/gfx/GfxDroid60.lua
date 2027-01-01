-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- CHEAPER FRAMES, SAME PICTURE (GFX-ANDROID60-1, tag "-- droid60"). Every saving has its own switch (true = on; false =
-- the code as it was, for A/B runs and tests). None of them turns an effect off or lowers a setting:
--
--   CULL     a static model part whose exact box (measured at load, GfxPbr3.measure -> part.bb60) lies wholly outside the
--            clip volume of the matrix it is drawn with is not submitted. The GPU would clip every triangle of it: same
--            pixels. Skeletons, swaying meshes and meshes whose vertices were replaced are never culled. The first WARM
--            scene draws of a model submit everything, so its run-time surface maps are all asked for at room entry as before.
--   UNI      CmdlMesh.draw's own uniforms are kept per shader across draws: a value the shader already holds is not sent
--   STATE    depth / blend / cull state is set only when it changes between the parts of one draw
--   WRAP     Image:setWrap with the wrap the image already has does nothing (LOVE binds the texture and sets it again)
--   SHADER   the model shader stays set between back-to-back model draws of a next-gen frame (as LAZY_MRT does for the
--            render targets); it is put back before anything else draws or asks for the shader
--   POST     with no sharpening left to do, the last full-screen pass writes the scene canvas itself (was: + a copy pass)
--   CLEARS   the normal / material-AO / motion targets are cleared together (one render pass on a tile GPU, not 2 - 3)
--   DISCARD  OFF. phones: a full-screen pass said the target's old content is not needed (no tile reload): noise and a
--            black picture on a user's phone (tilegarbage1, GfxPost)

--   ACTORS   (field) people and POKeMON standing far outside the picture are not posed and not drawn (D.actorOut)

--   MOVERS   (roads, plus/road/RoadMerge) a prop that moves is left out of the merged props: the tide sheet, moved every
--            frame, had all of a road's props baked again every frame (road R1: 3/4 of the frame's processor time)

local D = { MOVERS = true, ACTORS = true, CULL = true, UNI = true, STATE = true, WRAP = true, SHADER = true, POST = true, CLEARS = true, DISCARD = false } -- tilegarbage1: DISCARD off (noise / black picture on a phone)
D.NAMES = { "MOVERS", "ACTORS", "CULL", "UNI", "STATE", "WRAP", "SHADER", "POST", "CLEARS", "DISCARD" }
D.WARM = 60
D.stats = { models = 0, parts = 0, wrap = 0, uni = 0 }

-- droid602 (GFX-ANDROID60-2): the second round's switches, same rule (true = on, false = the code as it was)
--   POSE     a skeleton's clip channels are read through kept key states, unchanged joints keep their local matrix (GfxPose62)
--   SHRUN    the shadow passes draw a model's solid parts in runs without their textures and leave out what writes no depth
--   MAPHALF  TEXTURE SIZE HALF halves the enhanced textures' normal / material maps too (tex/TexEnhance.mapsFor; at load)
--   TEUNI    the enhanced maps' uniforms (TexEnhance.bindMaps: eight a part) are sent only when they change
--   UNI2     UNI for alphaCut / zBias / uvClampBox (CmdlMesh, with TexAlpha's own send of the cut) and GfxTev's five
--   REPOSE   in the field, a skeleton asked for the pose it holds (same clip, same clip frame, nothing else steering it) keeps it
D.NAMES2 = { "POSE", "SHRUN", "MAPHALF", "TEUNI", "UNI2", "REPOSE" }
for _, k in ipairs(D.NAMES2) do D[k] = true end
function D.apply() -- (switches that live in other modules)
  local P62 = require("src.colosseum.render.gfx.GfxPose62")
  P62.ON, P62.LOCAL = D.POSE, D.POSE
end
function D.all(on)
  for _, k in ipairs(D.NAMES) do D[k] = on and true or false end
  for _, k in ipairs(D.NAMES2) do D[k] = on and true or false end
  D.apply()
end

local abs = math.abs

-- ---- CULL ------------------------------------------------------------------------------------------
-- six planes of the clip volume from a row-major view-projection: 1 left 2 right 3 bottom 4 top 5 near 6 far
local PL = {}
for i = 1, 6 do PL[i] = { 0, 0, 0, 0 } end
local todo = {} -- the planes the model's box crosses (only those are tested per part)
local nTodo = 0

local function boxOf(self)
  local b = self._box60
  if b == nil then
    local x0, y0, z0, x1, y1, z1 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
    b = #self.parts > 0 and {} or false
    for _, p in ipairs(self.parts) do
      local q = p.bb60
      if not q then b = false; break end
      if q[1] < x0 then x0 = q[1] end; if q[2] < y0 then y0 = q[2] end; if q[3] < z0 then z0 = q[3] end
      if q[4] > x1 then x1 = q[4] end; if q[5] > y1 then y1 = q[5] end; if q[6] > z1 then z1 = q[6] end
    end
    if b then b[1], b[2], b[3], b[4], b[5], b[6] = x0, y0, z0, x1, y1, z1 end
    self._box60 = b
  end
  return b
end
D.boxOf = boxOf

-- (pure) -1 = wholly outside plane p, 1 = wholly inside, 0 = crossing. Rounding always errs towards "crossing".
local function side(p, b)
  local a1, a2, a3, d = p[1], p[2], p[3], p[4]
  local cx, cy, cz = (b[1] + b[4]) * 0.5, (b[2] + b[5]) * 0.5, (b[3] + b[6]) * 0.5
  local tx, ty, tz = a1 * cx, a2 * cy, a3 * cz
  local e = abs(a1) * (b[4] - b[1]) * 0.5 + abs(a2) * (b[5] - b[2]) * 0.5 + abs(a3) * (b[6] - b[3]) * 0.5
  local s = tx + ty + tz + d
  local eps = 1e-4 * (abs(tx) + abs(ty) + abs(tz) + abs(d) + e) + 1e-5
  if s + e < -eps then return -1 end
  if s - e > eps then return 1 end
  return 0
end
D._side = side

function D.planes(vp)
  local w1, w2, w3, w4 = vp[13], vp[14], vp[15], vp[16]
  for i = 0, 2 do
    local r = i * 4
    local a, b, c, d = vp[r + 1], vp[r + 2], vp[r + 3], vp[r + 4]
    local lo, hi = PL[i * 2 + 1], PL[i * 2 + 2]
    lo[1], lo[2], lo[3], lo[4] = w1 + a, w2 + b, w3 + c, w4 + d
    hi[1], hi[2], hi[3], hi[4] = w1 - a, w2 - b, w3 - c, w4 - d
  end
  return PL
end

-- may this model be tested at all?
function D.testable(self)
  return not self.skin and not self.hasSway and self._bb60mesh ~= nil and self._bb60mesh == self.mesh and boxOf(self) and true or false
end

-- CmdlMesh.draw, before anything is set: "out" = draw nothing, "some" = test the parts (D.partOut), nil = draw all
function D.model(self, vp, inShadow)
  if not D.testable(self) then return nil end
  if not inShadow then
    local n = (self._warm60 or 0) + 1
    self._warm60 = n
    if n <= D.WARM then return nil end
  end
  D.planes(vp)
  local b = self._box60
  nTodo = 0
  for i = 1, 6 do
    local s = side(PL[i], b)
    if s < 0 then D.stats.models = D.stats.models + 1; return "out" end
    if s == 0 then nTodo = nTodo + 1; todo[nTodo] = i end
  end
  if nTodo == 0 or #self.parts < 2 then return nil end
  return "some"
end

-- (after D.model said "some", in the same draw) is this part wholly outside? A part changed since load is never culled.
function D.partOut(p)
  local b = p.bb60
  if not b or p.first ~= b[7] or p.count > b[8] then return false end
  for k = 1, nTodo do
    if side(PL[todo[k]], b) < 0 then D.stats.parts = D.stats.parts + 1; return true end
  end
  return false
end

-- ACTORS: a person / POKeMON of the field that stands far outside the picture is neither posed nor drawn (a pose costs
-- more than its draw). "Far": a sphere of ACTOR_K x its rest-pose radius + ACTOR_PAD round it misses the view, so neither
-- its limbs nor its shadow (under 40 units for a person) can reach the picture. Never the player, the partner, a prop, or
-- anybody while a scene's camera or script holds the field (scene clips may carry a body away from its position).
D.ACTOR_K, D.ACTOR_PAD = 2, 60
local abox = { 0, 0, 0, 0, 0, 0 }
function D.actorOut(a, vp, owner)
  local m = a.m and a.m.mesh
  if not (m and m.skin and m.info and m.info.bmin and m.info.bmax and a.x and a.z) or type(vp) ~= "table" then return false end
  if a.role == "prop" or a.role == "ambient" or a.role == "player" or a == owner.player or a == owner.partner then return false end
  local cut = owner.scripts and owner.scripts.cut
  if cut and (cut.cam or cut.evcam or cut.xd39o5hold) then return false end
  if owner.events and owner.events.phase then return false end
  local lo, hi = m.info.bmin, m.info.bmax
  local dx, dy, dz = math.max(abs(lo[1]), abs(hi[1])), math.max(abs(lo[2]), abs(hi[2])), math.max(abs(lo[3]), abs(hi[3]))
  local s = type(a.scale) == "number" and abs(a.scale) or 1
  local r = math.sqrt(dx * dx + dy * dy + dz * dz) * D.ACTOR_K * math.max(s, 1) + D.ACTOR_PAD
  local y = type(a.y) == "number" and a.y or 0
  abox[1], abox[2], abox[3], abox[4], abox[5], abox[6] = a.x - r, y - r, a.z - r, a.x + r, y + r, a.z + r
  D.planes(vp)
  for i = 1, 5 do if side(PL[i], abox) < 0 then D.stats.actors = (D.stats.actors or 0) + 1; return true end end
  return false
end

-- which parts may be skipped is fixed BEFORE the loop (a nested draw inside a hook would reuse the planes)
function D.markParts(parts, out)
  for k = #out, 1, -1 do out[k] = nil end
  for i = 1, #parts do out[i] = D.partOut(parts[i]) end
  return out
end

-- ---- REPOSE (droid602): does this skin (render/CmdlSkin) hold exactly the pose asked for? ----------------
-- Only on a plain field frame (no scene camera: the opening's scenes write bones of their own), and only a skeleton that
-- nothing but its clip steers: no look (Look51), no gait (FollowGait), no hook, no constraint, no pose function of its own, no
-- billboard. `free62` on the skin = its last pose was made under these conditions.
function D.posed(skin, st, clip, frame)
  local sk = skin.skeleton
  local owner = st and st.kind == "field" and st.owner or nil
  local cut = owner and owner.scripts and owner.scripts.cut
  local free = owner and owner.npcs and not (cut and cut.cam) and skin.mode == "gpu" and sk and not (sk.look51 or sk.follow1 or sk.chanHook or sk.cnst35 or sk.cpAct
    or sk._fx3cnst or sk._plusFishOn or sk._plusSwimOn or rawget(sk, "pose")) and not (skin.cm and skin.cm._bill) and true or false
  if free and skin.free62 and skin.lastClip == clip and skin.lastFrame == frame and type(frame) == "number" then
    D.stats.reposed = (D.stats.reposed or 0) + 1
    return true
  end
  skin.free62 = free
  return false
end

-- ---- SHRUN (droid602): what a depth-only pass really needs of a model -----------------------------------
-- D.solid[image] = true: an image known to hold no see-through texel (TexCache: a DXT1 without punch-through blocks)
D.solid = setmetatable({}, { __mode = "k" })
-- (pure) a PNG's own word that it has no alpha: colour type 0 / 2 (grey / RGB) and no colour-key chunk before its pixels; a JPEG
function D.pngSolid(b)
  if type(b) ~= "string" then return false end
  if b:sub(1, 3) == "\255\216\255" then return true end
  if b:sub(1, 8) ~= "\137PNG\r\n\26\n" then return false end
  local ct = b:byte(26)
  if ct ~= 0 and ct ~= 2 then return false end
  local at, t = b:find("IDAT", 27, true), b:find("tRNS", 27, true)
  return not (t and (not at or t < at))
end
local runPool = setmetatable({}, { __mode = "k" }) -- mesh -> its run records, reused every pass
D._runPool = runPool
-- CmdlMesh.draw in the shadow / spot pass: `parts` in draw order -> a shorter list that writes the same depths:
--   * a part that writes no depth (glass, glows: XLU without z update) is left out - the map holds nothing else;
--   * a part that cannot discard a texel (its image is solid or it has none, no texture layers, whole material alpha) needs
--     no texture; neighbours of that kind in the index buffer go out as ONE draw. The vertex alpha test stays (same cut);
--   * test = true: parts outside the light's box (D.partOut) are left out as before.
-- Every other part is drawn by its own record, unchanged. opts.noCull is on in these passes: no cull state differs.
function D.shadowRuns(self, parts, test, z14)
  local rec = runPool[self]
  if not rec then rec = { out = {}, runs = {} }; runPool[self] = rec end
  local out, runs, n, nr = rec.out, rec.runs, 0, 0
  local solid, run = D.solid, nil
  local ta = parts[1] and parts[1]._ta or nil
  for i = 1, #parts do
    local p = parts[i]
    local xlu = p.translucent
    local zw
    if z14 and p.zRec then zw = p.zWrite else zw = (not xlu or (z14 and p.xluZ == true)) and not p.noZUpdate end
    if zw and not (test and D.partOut(p)) then
      local img = p.image
      if not xlu and not (z14 and p.zRec and p.zFunc ~= "lequal") and (not img or solid[img] or p.noTexAlpha) and not p.layers and not p.mask and not p.blend
          and (p.zBias or 0) < 1e-4 and p.diffuse[4] >= 1 then -- cpzf2: (was == 0) a depth rank (plus/zfight/ZBias: 5e-5 at most) orders ties in the picture; a shadow needs none
        local cutless = p.noTexAlpha or false
        if run and run.noTexAlpha == cutless and run.first + run.count == p.first then run.count = run.count + p.count
        else
          nr = nr + 1
          run = runs[nr]
          if not run then
            run = { diffuse = { 1, 1, 1, 1 }, wrapS = "repeat", wrapT = "repeat", uvScale = { 1, 1 }, uvOffset = { 0, 0 }, sphere = 0, envOp = 0, cull = 0, translucent = false, run62 = true }
            runs[nr] = run
          end
          run.first, run.count, run.noTexAlpha, run._ta = p.first, p.count, cutless, ta
          n = n + 1; out[n] = run
        end
      else n = n + 1; out[n] = p end
    end
  end
  for k = #out, n + 1, -1 do out[k] = nil end
  D.stats.shIn, D.stats.shOut = (D.stats.shIn or 0) + #parts, (D.stats.shOut or 0) + n
  return out
end

-- ---- UNI: what CmdlMesh.draw last sent to each shader -----------------------------------------------
local held = setmetatable({}, { __mode = "k" })
local Plain606 = require("src.colosseum.render.gfx.GfxPlain606") -- droid606
D._held = held
-- the record of a shader; emptied when the last draw with it did not finish
function D.uni(sh)
  if not D.UNI then held[sh] = nil; return nil end -- draws that send everything are not noted: nothing kept may outlive them
  local u = held[sh]
  if not u then u = {}; held[sh] = u; Plain606.seed(sh, u) -- droid606: seed (a plain variant holds four switches as constants)
  elseif not u.ok then for k in pairs(u) do u[k] = nil end; Plain606.seed(sh, u) end -- droid606
  u.ok = false
  return u
end
-- true when u already holds these n numbers under key; else they are noted (the caller sends them)
function D.same(u, key, v, n)
  local o = u[key]
  if o then
    local eq = true
    for i = 1, n do if o[i] ~= v[i] then eq = false; break end end
    if eq then return true end
  else o = {}; u[key] = o end
  for i = 1, n do o[i] = v[i] end
  return false
end

-- ---- MOVERS: has this prop moved since the last look? Once seen moving, it stays out of the merged set -----
-- droid602: drawn alone it kept its shading of the merged set: there its vertices were in world space, so its light set met
-- its world normals; an actor's own draw lights its MODEL normals (a turned prop is lit from another side). The set's
-- directions go into the prop's space instead (FieldActor's lights19 hook).
local mvO, mvL = {}, setmetatable({}, { __mode = "k" })
local function mvLights(self, w)
  local src = self.m and self.m.rec and self.m.rec.lights
  if not (src and src.inf) then return nil end
  local t = mvL[self]
  if not t or t.src ~= src then
    t = { src = src, set = {} }
    for k, v in pairs(src) do t.set[k] = v end
    t.set.inf = {}
    for i, l in ipairs(src.inf) do local c = {}; for k, v in pairs(l) do c[k] = v end; t.set.inf[i] = c end
    mvL[self] = t
  end
  local s = math.sqrt(w[1] * w[1] + w[5] * w[5] + w[9] * w[9])
  s = s > 1e-9 and 1 / s or 1
  for i, l in ipairs(src.inf) do
    local c, x, y, z = t.set.inf[i], l[1], l[2], l[3]
    c[1] = (w[1] * x + w[5] * y + w[9] * z) * s
    c[2] = (w[2] * x + w[6] * y + w[10] * z) * s
    c[3] = (w[3] * x + w[7] * y + w[11] * z) * s
  end
  return t.set
end
D._mvLights = mvLights -- (tests)
local function mvDraw(self, vp, view, opts)
  for k in pairs(mvO) do mvO[k] = nil end
  for k, v in pairs(opts or {}) do mvO[k] = v end
  mvO.lights19 = mvO.lights19 or mvLights
  return require("src.colosseum.field.FieldActor").draw(self, vp, view, mvO)
end
function D.mover(a)
  if not D.MOVERS then
    if rawget(a, "draw") == mvDraw then rawset(a, "draw", nil) end
    return false
  end
  if a._mover60 then
    if rawget(a, "draw") == nil then rawset(a, "draw", mvDraw) end
    return true
  end
  local x, y, z = a._mx60, a._my60, a._mz60
  a._mx60, a._my60, a._mz60 = a.x, a.y, a.z
  if x ~= nil and (x ~= a.x or y ~= a.y or z ~= a.z) then a._mover60 = true; return true end
  return false
end

-- ---- WRAP --------------------------------------------------------------------------------------------
local wS, wT = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
D._wS, D._wT = wS, wT -- droid607 (GfxBind607: a picture's wrap without a call)
D.WRAP607 = true
function D.wrapSetter(old)
  return function(img, s, t, r)
    local t2 = t or s
    if D.WRAP and r == nil and s ~= nil and wS[img] == s and wT[img] == t2 then
      D.stats.wrap = D.stats.wrap + 1
      return true
    end
    wS[img], wT[img] = nil, nil
    local a = old(img, s, t2, r or t2)
    if r == nil and a ~= false then wS[img], wT[img] = s, t2 end
    return a
  end
end
function D.installWrap()
  if D._wrapOn then return end
  D._wrapOn = true
  pcall(function()
    local img = love.graphics.newImage(love.image.newImageData(1, 1))
    local mt = getmetatable(img)
    local idx = mt and (type(mt.__index) == "table" and mt.__index or mt)
    if idx and type(idx.setWrap) == "function" then idx.setWrap = D.wrapSetter(idx.setWrap) end
    img:release()
  end)
  pcall(function() -- droid607: a phone's halved pictures (TexFit7) are canvases, a type of its own: theirs went to the driver for every part drawn
    local cv = love.graphics.newCanvas(1, 1, { dpiscale = 1 })
    local mt = getmetatable(cv)
    local idx = mt and (type(mt.__index) == "table" and mt.__index or mt)
    if idx and type(idx.setWrap) == "function" then
      local old = idx.setWrap
      idx.setWrap = D.wrapSetter(function(...) if D.WRAP607 == false then old(...); return false end return old(...) end)
    end
    cv:release()
  end)
end

-- ---- SHADER: pending "back to the default shader" -------------------------------------------------------
D.shPend = false
D.keepShader = false -- (Gfx: true while a lazy next-gen model draw runs)
local realSet
function D.hookShader()
  if D._shHook then return end
  D._shHook = true
  local G = love.graphics
  local oS, oG = G.setShader, G.getShader
  realSet = oS
  G.setShader = function(...) D.shPend = false; return oS(...) end
  G.getShader = function(...) if D.shPend then D.shPend = false; oS() end return oG(...) end
end
function D.resolveShader()
  if D.shPend then D.shPend = false; (realSet or love.graphics.setShader)() end
end

function D.install()
  require("src.colosseum.render.CmdlMesh").D60 = D
  D.installWrap()
end

return D
