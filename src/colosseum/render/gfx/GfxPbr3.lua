-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE PBR MODEL'S COST (graphics PBR round 3: a performance pass, the look unchanged).
--
-- Measured (kit scratch_claude/colosseum/pbr2, docs/colosseum/GRAPHICS.md "PBR round 3", repeated runs, medians):
-- in Phenac's plaza and on the + road the PBR model costs about what round 9 does (Phenac and the road have no point
-- lights: the PBR light loops run 0 times there); round 2's "26 vs 22 ms" was one sample taken while the new
-- bevelled maps were still being built. Where the cost is: the point-light loops in rooms that have lights (up to 4
-- in the disc's rooms, 8 max), the debug views' values computed on every pixel.
--
-- What changes (same pixels - tests/colosseum_pbr3_test.lua draws round 2's and round 3's shader):
--   * the debug views' per-pixel values (KSeen / SpecSeen / LSeen) only while a debug view is shown (GfxPbr1);
--   * a light whose weight is 0 adds no highlight: its lobe / Fresnel are skipped (the product was 0);
--   * PER-PART LIGHT CULLING (this module): for the field's room / the battle's stage (world-space parts: centre =
--     models/Sky23's sample, reach = the farthest of ALL its vertices, measured here at load), a light whose largest
--     possible weight anywhere on the part (attenuation at the nearest point of the part's bounding sphere, the
--     angular term at its maximum) times its brightest channel is below CULL_EPS is left out of both PBR loops for
--     that part (`ngPbrMask`, one bit per light) - under ~1/1000 of a colour channel (half an 8-bit step is 1/510).
-- Characters, props and other models keep every light (mask 255).
-- OFF: P3.ON = false sends 255 (every light). Below next-gen / ROUND 9 nothing here runs (the loops are PBR's).

local P3 = {}
P3.ON = true
P3.CULL_EPS = 2e-4
P3.ALL = 255
P3.stats = { parts = 0, culled = 0, kept = 0 }

-- (pure) the largest weight a local light can have on a sphere (centre c, radius r), as ngPbrLoc computes it:
-- angular term at its maximum over ca in [-1, 1], attenuation at the sphere's nearest point, capped at 4
function P3.maxWeight(light, c, r)
  local l = light.l or light
  local px, py, pz = l[1] or 0, l[2] or 0, l[3] or 0
  local dx, dy, dz = px - c[1], py - c[2], pz - c[3]
  local d = math.max(0, math.sqrt(dx * dx + dy * dy + dz * dz) - (r or 0))
  local a = light.a or { 1, 0, 0 }
  local ang = (light.pos and light.pos[4] or 1) > 1.5 and (a[1] + math.abs(a[2]) + math.max(a[3], 0)) or (a[1] + a[2] + a[3])
  ang = math.max(ang, 0)
  local k = light.k or { 1, 0, 0 }
  if (k[2] or 0) < 0 or (k[3] or 0) < 0 then return 4 end -- not monotonic in d: never culled
  local att = math.max(k[1] + k[2] * d + k[3] * d * d, 1e-4)
  return math.min(ang / att, 4)
end

-- (pure) the mask of lights (list of GfxLights.locals entries) that can reach a part (centre c, reach r)
function P3.mask(lights, c, r, eps)
  eps = eps or P3.CULL_EPS
  local m = 0
  for i, e in ipairs(lights or {}) do
    if i > 8 then break end
    local col = e.col or { 1, 1, 1 }
    local br = math.max(col[1] or 0, col[2] or 0, col[3] or 0)
    if P3.maxWeight(e, c, r) * br >= eps then m = m + 2 ^ (i - 1) end
  end
  return m
end

-- every part's exact reach from its sampled centre (Sky23's c23): all of its vertices, once at the model's load
-- (CmdlMesh._centroids); get(k) = the k-th index's vertex x, y, z or nil
-- -- pbr3 (r3b): and every part's box extents p.ext3 = { dx, dy, dz } (model space; GfxXdKinds: a pane standing up is
-- not a water surface)
function P3.measure(parts, get)
  for _, p in ipairs(parts or {}) do
    local c = p.c23
    local e2 = 0
    local x0, y0, z0, x1, y1, z1 = math.huge, math.huge, math.huge, -math.huge, -math.huge, -math.huge
    local last = (p.first or 1) - 2 + (p.count or 0)
    for k = (p.first or 1) - 1, last do
      local x, y, z = get(k)
      if x then
        if c then
          local d2 = (x - c[1]) ^ 2 + (y - c[2]) ^ 2 + (z - c[3]) ^ 2
          if d2 > e2 then e2 = d2 end
        end
        if x < x0 then x0 = x end; if x > x1 then x1 = x end
        if y < y0 then y0 = y end; if y > y1 then y1 = y end
        if z < z0 then z0 = z end; if z > z1 then z1 = z end
      end
    end
    if c then p.reach3 = math.sqrt(e2) end
    if x1 >= x0 then p.ext3 = { x1 - x0, y1 - y0, z1 - z0 } end
    if x1 >= x0 then p.bb60 = { x0, y0, z0, x1, y1, z1, p.first or 1, p.count or 0 } end -- droid60: the part's exact box + what it was measured for (GfxDroid60 CULL)
  end
end

local lastMask = setmetatable({}, { __mode = "k" })

-- -- pbr3 (r3b): the parts' mask cache is keyed on WHAT the lights are, not on the frame's light table (Gfx builds
-- a new st.lightU every frame, so a table key missed on every draw: the masks were recomputed each frame). The
-- key = each light's world record + the values the bound reads (kind, colour, falloff, angular), once per frame.
local sigOf = setmetatable({}, { __mode = "k" })
function P3.sig(U)
  local s = sigOf[U]
  if s then return s end
  local t = {}
  for i, e in ipairs(U.loc or {}) do
    if i > 8 then break end
    local c, k, a = e.col or {}, e.k or {}, e.a or {}
    local w = type(e.l) == "table" and e.l or e
    t[i] = ("%s|%s,%s,%s|%s|%s,%s,%s|%s,%s,%s|%s,%s,%s"):format(tostring(e.l), tostring(w[1]), tostring(w[2]), tostring(w[3]), tostring(e.pos and e.pos[4]), tostring(c[1]), tostring(c[2]), tostring(c[3]),
      tostring(k[1]), tostring(k[2]), tostring(k[3]), tostring(a[1]), tostring(a[2]), tostring(a[3]))
  end
  s = table.concat(t, ";")
  sigOf[U] = s
  return s
end

-- per frame (GfxPbr1.sendFrame): every light on until a part says otherwise
function P3.sendFrame(sh)
  lastMask[sh] = P3.ALL
  if sh:hasUniform("ngPbrMask") then pcall(sh.send, sh, "ngPbrMask", P3.ALL) end
end

function P3.reset607(sh) if lastMask[sh] ~= P3.ALL then P3.sendFrame(sh) end end -- droid607 (GfxSend607: only when the last part left another mask)

-- per draw (GfxSurface's binder, after GfxPbr1.sendDraw): the light mask of the part being drawn
function P3.sendDraw(sh, st, part)
  local m = P3.ALL
  if P3.ON and st and st.ng and st.drawEnv and part and part.c23 and part.reach3 and st.lightU and st.lightU.loc then
    local o = st.owner
    local model = st.drawModel
    if type(o) == "table" and model ~= nil and (model == o.room or model == o.stage) then
      local key = P3.sig(st.lightU) -- pbr3 (r3b): stable across frames
      local c = part._p3
      if c and c.key == key then m = c.mask
      else
        m = P3.mask(st.lightU.loc, part.c23, part.reach3)
        part._p3 = { key = key, mask = m }
        P3.stats.parts = P3.stats.parts + 1
        local n = #st.lightU.loc
        local kept = 0
        for i = 1, math.min(n, 8) do if math.floor(m / 2 ^ (i - 1)) % 2 == 1 then kept = kept + 1 end end
        P3.stats.kept = P3.stats.kept + kept
        P3.stats.culled = P3.stats.culled + (math.min(n, 8) - kept)
      end
    end
  end
  if lastMask[sh] ~= m then
    lastMask[sh] = m
    if sh:hasUniform("ngPbrMask") then pcall(sh.send, sh, "ngPbrMask", m) end
  end
end

return P3
