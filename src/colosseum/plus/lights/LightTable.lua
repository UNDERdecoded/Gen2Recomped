-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ NIGHT LIGHTS (lights round 1): WHAT gives light, per library piece (COLOSSEUM_PLUS.md 20).
--
-- Every library piece (assets/catalog: disc pieces BY REFERENCE and the originals) can carry a light:
--
--   kind    lamp | lantern | fire | lava | neon | screen | window | vehicle   (the KINDS below: colour, flicker,
--           how big the light is for the piece's size, where on the piece it sits)
--   at      { u, v, w } the socket as fractions of the piece's bounds (0..1 across x, up y, across z; model space)
--   sockets { { u, v, w }, ... } several sockets (a truck's two headlights, a platform's lamps)
--   col     { r, g, b } a colour of its own (a red light bar, a green screen)
--   r / i   radius (u) / intensity of its own (else from the bounds and the kind)
--   panel   { face = "+z" | "-z" | "+x" | "-x", u0, u1, v0, v1 } a glowing face (neon, screens) on the bounds
--   windows { { face, u0, u1, v0, v1, lit? }, ... } window rectangles on a disc building's bounds (glow as panes)
--   none    true: never a light (a false hit of the name rules)
--
-- Where the record comes from, first hit wins:
--   1. the catalog row's own `light = { ... }` (any author may add one to a catalog row: data, no code);
--   2. lights/LightPieces.lua (this round's table: the pieces placed in the + rooms today);
--   3. AUTO-TAGGING by the piece's id / title / tags words (lamp, lantern, neon, fire, screen, truck ...);
--   4. building-kit shells: their LIT WINDOW PANES (assets/BuildKit's "lit" surface, read when the model is
--      built - one "-- lights1" line in BuildKit.fieldModel) glow as windows.
-- Sizes: the light's radius, intensity, halo and ground pool scale with the piece's bounds (a big street lamp
-- throws a wider pool than a barrel lantern; a furnace shed's fire more than a campfire).
-- Pure Lua (no LÖVE): the tests read it directly. No disc data in this file.

local T = {}

-- kind: colour, intensity, radius per unit of size (rK x the bounds' diagonal, clamped), halo (x the head's
-- width, clamped), ground pool (x the radius), flicker depth, default socket height (v), warm / cool
T.KINDS = {
  lamp    = { col = { 1.00, 0.80, 0.52 }, i = 1.00, rK = 1.9, rMin = 55, rMax = 150, haloK = 0.55, haloMin = 4.5, haloMax = 12, poolK = 0.45, flick = 0.00, v = 0.94 },
  lantern = { col = { 1.00, 0.63, 0.30 }, i = 0.85, rK = 3.0, rMin = 38, rMax = 110, haloK = 0.75, haloMin = 3.5, haloMax = 9, poolK = 0.50, flick = 0.10, v = 0.80 },
  fire    = { col = { 1.00, 0.50, 0.17 }, i = 1.10, rK = 3.6, rMin = 45, rMax = 170, haloK = 0.80, haloMin = 5, haloMax = 22, poolK = 0.55, flick = 0.28, v = 0.35 },
  lava    = { col = { 1.00, 0.36, 0.10 }, i = 0.95, rK = 2.4, rMin = 45, rMax = 160, haloK = 0.70, haloMin = 6, haloMax = 26, poolK = 0.60, flick = 0.12, v = 0.25 },
  neon    = { col = { 0.42, 0.85, 1.00 }, i = 0.80, rK = 1.6, rMin = 30, rMax = 120, haloK = 0.45, haloMin = 3, haloMax = 14, poolK = 0.45, flick = 0.03, v = 0.60 },
  screen  = { col = { 0.55, 0.86, 1.00 }, i = 0.50, rK = 1.4, rMin = 22, rMax = 70, haloK = 0.40, haloMin = 2.5, haloMax = 10, poolK = 0.40, flick = 0.02, v = 0.55 },
  window  = { col = { 1.00, 0.70, 0.36 }, i = 0.60, rK = 0.9, rMin = 40, rMax = 120, haloK = 1.00, haloMin = 3, haloMax = 14, poolK = 0.40, flick = 0.00, v = 0.40 },
  vehicle = { col = { 1.00, 0.93, 0.76 }, i = 0.45, rK = 0.9, rMin = 40, rMax = 110, haloK = 0.12, haloMin = 2.5, haloMax = 6, poolK = 0.55, flick = 0.00, v = 0.35 },
}
-- warm (lamps, fire) vs cool (neon, screens): for the report / tests
T.WARM = { lamp = true, lantern = true, fire = true, lava = true, window = true, vehicle = true }

-- AUTO-TAGGING: words of the piece's ref / title / tags -> kind (first rule that matches)
T.RULES = {
  { kind = "lava", words = { "lava", "magma" } },
  { kind = "fire", words = { "campfire", "brazier", "torch", "furnace", "kiln", "bonfire", "fire_pit", "firepit", "fire" } },
  { kind = "neon", words = { "neon", "tube_light", "light_bar", "lit_panel" } },
  { kind = "lantern", words = { "lantern" } },
  { kind = "lamp", words = { "lamp", "sconce", "streetlight", "street_light", "lamppost", "light" } },
  { kind = "screen", words = { "screen", "terminal", "monitor", "tv" } },
  { kind = "vehicle", words = { "truck", "locomotive", "bus" } },
}
-- words that look like a light but are not (checked first)
T.NOT = { "lighthouse_stump", "lightning", "lightweight", "flight", "highlight", "slight", "twilight", "skylight_frame" }

local function hasWord(s, w)
  -- a whole word inside a ref / id / title (separators: start, end, _ . space -)
  s = " " .. s:lower():gsub("[%._%-]", " ") .. " "
  w = w:lower():gsub("[%._%-]", " ")
  return s:find(" " .. w .. " ", 1, true) ~= nil
end
T._hasWord = hasWord

-- the kind for a piece by its words -> kind | nil
function T.autoKind(ref, def)
  local words = { tostring(ref or "") }
  if type(def) == "table" then
    if def.id then words[#words + 1] = tostring(def.id) end
    if def.title then words[#words + 1] = tostring(def.title) end
    for _, t in ipairs(type(def.tags) == "table" and def.tags or {}) do words[#words + 1] = tostring(t) end
  end
  local all = table.concat(words, " "):lower()
  for _, n in ipairs(T.NOT) do if all:find(n, 1, true) then return nil end end
  for _, r in ipairs(T.RULES) do
    for _, w in ipairs(r.words) do
      for _, s in ipairs(words) do if hasWord(s, w) then return r.kind end end
    end
  end
  return nil
end

local PIECES -- lights/LightPieces.lua (lazy)
function T.pieces()
  if PIECES == nil then
    local ok, t = pcall(require, "src.colosseum.plus.lights.LightPieces")
    PIECES = (ok and type(t) == "table") and t or {}
  end
  return PIECES
end
function T._setPieces(t) PIECES = t end -- tests

-- the light record of a piece -> rec | nil, source ("catalog" | "table" | "auto")
function T.recordFor(ref, def)
  if type(def) == "table" and type(def.light) == "table" then
    if def.light.none then return nil, "catalog" end
    return def.light, "catalog"
  end
  local p = ref and T.pieces()[ref]
  if p ~= nil then
    if p == false or p.none then return nil, "table" end
    return p, "table"
  end
  local k = T.autoKind(ref, def)
  if k then return { kind = k }, "auto" end
  return nil
end

local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end

-- WINDOWS marked on a disc building piece (no kit buffers to read): rectangles on the faces of its bounds,
--   windows = { { face = "+z", u0, u1, v0, v1 }, ... }   (fractions across the face / up; lit = true: always on)
-- -> panes in the kit's shape (T.panesOf), so they glow and light like a kit building's
function T.facePanes(list, bmin, bmax)
  local out = {}
  local w, h, d = bmax[1] - bmin[1], bmax[2] - bmin[2], bmax[3] - bmin[3]
  for _, r in ipairs(list or {}) do
    local f = r.face or "+z"
    local u0, u1, v0, v1 = r[1] or r.u0 or 0.4, r[2] or r.u1 or 0.6, r[3] or r.v0 or 0.4, r[4] or r.v1 or 0.6
    local y0, y1 = bmin[2] + h * v0, bmin[2] + h * v1
    local q
    if f == "+z" or f == "-z" then
      local z = f == "+z" and bmax[3] or bmin[3]
      local x0, x1 = bmin[1] + w * u0, bmin[1] + w * u1
      q = { { x0, y0, z }, { x1, y0, z }, { x1, y1, z }, { x0, y1, z }, n = { 0, 0, f == "+z" and 1 or -1 } }
    else
      local x = f == "+x" and bmax[1] or bmin[1]
      local z0, z1 = bmin[3] + d * u0, bmin[3] + d * u1
      q = { { x, y0, z0 }, { x, y0, z1 }, { x, y1, z1 }, { x, y1, z0 }, n = { f == "+x" and 1 or -1, 0, 0 } }
    end
    q.lit = r.lit ~= false
    out[#out + 1] = q
  end
  return out
end

-- the emitters of a piece in MODEL space (bounds bmin / bmax) -> list | {}
-- each: { kind, x, y, z, r, i, col, halo, pool, flick, panel = { 4 corners } | nil, fwd = { x, z } | nil }
function T.emitters(rec, bmin, bmax)
  local out = {}
  if type(rec) ~= "table" then return out end
  bmin, bmax = bmin or { -4, 0, -4 }, bmax or { 4, 10, 4 }
  if rec.windows then
    for _, e in ipairs(T.windowEmitters(T.facePanes(rec.windows, bmin, bmax), bmin, bmax)) do out[#out + 1] = e end
    if not rec.kind or rec.kind == "window" then return out end
  end
  local K = T.KINDS[rec.kind] or T.KINDS.lamp
  local w, h, d = math.max(0.5, bmax[1] - bmin[1]), math.max(0.5, bmax[2] - bmin[2]), math.max(0.5, bmax[3] - bmin[3])
  local diag = math.sqrt(w * w + h * h + d * d)
  local r = rec.r or clamp(diag * K.rK, K.rMin, K.rMax)
  local i = (rec.i or K.i) * clamp(math.sqrt(diag / 30), 0.7, 1.35)
  local head = math.max(math.min(w, d), math.min(math.max(w, d), h * 0.35))
  local halo = rec.halo or clamp(head * K.haloK, K.haloMin, K.haloMax)
  local col = rec.col or K.col
  local sockets = rec.sockets or { rec.at or { 0.5, K.v, 0.5 } }
  for _, s in ipairs(sockets) do
    local e = { kind = rec.kind or "lamp", r = r, i = i / math.sqrt(#sockets), col = col, halo = halo, pool = rec.pool or r * K.poolK,
      flick = rec.flick or K.flick, x = bmin[1] + w * (s[1] or 0.5), y = bmin[2] + h * (s[2] or K.v), z = bmin[3] + d * (s[3] or 0.5) }
    if rec.fwd then e.fwd = { rec.fwd[1], rec.fwd[2] } end
    out[#out + 1] = e
  end
  -- a glowing face (neon / screens): a rectangle on one face of the bounds, a little proud of it
  local pn = rec.panel
  if pn == nil and (rec.kind == "neon" or rec.kind == "screen") then pn = { face = "+z" } end
  if type(pn) == "table" and out[1] then
    local u0, u1, v0, v1 = pn.u0 or 0.08, pn.u1 or 0.92, pn.v0 or 0.15, pn.v1 or 0.9
    local y0, y1 = bmin[2] + h * v0, bmin[2] + h * v1
    local f = pn.face or "+z"
    local q
    if f == "+z" or f == "-z" then
      local z = f == "+z" and bmax[3] + 0.3 or bmin[3] - 0.3
      local x0, x1 = bmin[1] + w * u0, bmin[1] + w * u1
      q = { { x0, y0, z }, { x1, y0, z }, { x1, y1, z }, { x0, y1, z } }
    else
      local x = f == "+x" and bmax[1] + 0.3 or bmin[1] - 0.3
      local z0, z1 = bmin[3] + d * u0, bmin[3] + d * u1
      q = { { x, y0, z0 }, { x, y0, z1 }, { x, y1, z1 }, { x, y1, z0 } }
    end
    out[1].panel = q
  end
  return out
end

-- BUILDING-KIT windows: the "lit" panes' quads out of the kit's vertex buffers (BuildKit.fieldModel's parts:
-- 12 floats a vertex, 6 vertices a tile: 1, 2, 3, 1, 3, 4) -> { { p1, p2, p3, p4, n } ... } (model space)
function T.panesOf(parts)
  local out = {}
  for _, pt in ipairs(parts or {}) do
    if (pt.surface == "lit" or pt.surface == "window") and type(pt.verts) == "table" then
      local v = pt.verts
      for o = 0, #v - 72, 72 do
        local function P(k) local b = o + (k - 1) * 12; return { v[b + 1], v[b + 2], v[b + 3] } end
        out[#out + 1] = { P(1), P(2), P(3), P(6), n = { v[o + 10], v[o + 11], v[o + 12] }, lit = pt.surface == "lit" }
      end
    end
  end
  return out
end

-- whether a window pane is lit tonight: the kit's own lit panes always, the others by a fixed hash of where the
-- pane is (about T.HOME_SHARE of them: somebody is home) - the same panes every night
T.HOME_SHARE = 0.45
function T.paneOn(q)
  if q.lit then return true end
  local x, y, z = q[1][1] + q[3][1], q[1][2] + q[3][2], q[1][3] + q[3][3]
  local h = math.sin(x * 12.9898 + y * 78.233 + z * 37.719) * 43758.5453
  return (h - math.floor(h)) < T.HOME_SHARE
end

-- a kit building's window emitters (model space): the panes on tonight glow; ONE light per facing side (the
-- panes' middle, pushed out along the side's normal), radius from the side's width -> list
function T.windowEmitters(panes, bmin, bmax)
  local out = {}
  if type(panes) ~= "table" or #panes == 0 then return out end
  local K = T.KINDS.window
  local sides = {}
  for _, q in ipairs(panes) do
    if T.paneOn(q) then
    local n = q.n or { 0, 0, 1 }
    local key = ("%d,%d"):format(math.floor(n[1] * 2 + 0.5), math.floor(n[3] * 2 + 0.5))
    local s = sides[key]
    if not s then s = { n = n, cx = 0, cy = 0, cz = 0, c = 0, lo = math.huge, hi = -math.huge, panes = {} }; sides[key] = s; sides[#sides + 1] = s end
    for k = 1, 4 do s.cx, s.cy, s.cz = s.cx + q[k][1] / 4, s.cy + q[k][2] / 4, s.cz + q[k][3] / 4 end
    s.c = s.c + 1
    local along = math.abs(n[1]) > 0.5 and q[1][3] or q[1][1]
    s.lo, s.hi = math.min(s.lo, along), math.max(s.hi, along)
    s.panes[#s.panes + 1] = q
    end
  end
  for _, s in ipairs(sides) do
    local cx, cy, cz = s.cx / s.c, s.cy / s.c, s.cz / s.c
    local span = math.max(10, s.hi - s.lo)
    local r = clamp(span * 1.3 + 30, K.rMin, K.rMax)
    out[#out + 1] = { kind = "window", x = cx + s.n[1] * 10, y = math.max((bmin and bmin[2] or 0) + 8, cy - 6), z = cz + s.n[3] * 10,
      r = r, i = K.i * clamp(math.sqrt(s.c / 2), 0.7, 1.4), col = K.col, halo = 0, pool = 0, flick = 0, panes = s.panes, n = s.n }
  end
  return out
end

-- the light colour at a flicker phase (pure; tests): 1 +- flick, smooth two-tone noise
function T.flicker(flick, t, ph)
  if not flick or flick <= 0 then return 1 end
  local s = math.sin(t * 9.1 + ph) * 0.5 + math.sin(t * 23.3 + ph * 1.7) * 0.3 + math.sin(t * 3.7 + ph * 0.3) * 0.2
  return 1 + flick * s
end

return T
