-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE COLOSSEUM TOUCH LAYOUT (front round 13): where each GameCube-style
-- on-screen control sits, how big and how opaque it is and whether it shows,
-- per GAME (profile "colosseum" / "plus" = COLOSSEUM+) and per ORIENTATION
-- (portrait / landscape, as the launcher's other games keep theirs, #633).
--
-- Saved in the save dir beside the game's other options: colosseum_touch.lua
-- (plain data; the launcher's editor ui/colosseum/front/TouchEditor13 and the
-- game's overlay front/Touch13 both read it). A COLOSSEUM+ profile that was
-- never edited follows the COLOSSEUM one (inherit).
--
-- Positions are centres as fractions of the usable (safe) rect; sizes are a
-- fraction of the rect's SHORT edge (so a phone and a tablet get the same
-- proportions), times the control's own size multiplier.
-- Pure: love.filesystem only in load / save.

local M = {}
M.PATH = "colosseum_touch.lua"
M.VERSION = 1
M.PROFILES = { "colosseum", "plus" }
M.PROFILE_NAMES = { colosseum = "POKEMON COLOSSEUM", plus = "HEART OF ORRE" } -- cprename1: COLOSSEUM: HEART OF ORRE (profile id stays "plus")
M.ORIENTATIONS = { "portrait", "landscape" }

-- the controls, drawn in this order (front/Touch13 draws each one's art)
M.CONTROLS = { "stick", "dpad", "l", "r", "z", "start", "y", "x", "b", "a" }
M.LABELS = { stick = "CONTROL STICK", dpad = "+ CONTROL PAD", a = "A", b = "B", x = "X", y = "Y", z = "Z", start = "START",
  l = "L TRIGGER", r = "R TRIGGER" }
-- shape: w / h of the drawn art per unit size (a size is the art's width)
M.ASPECT = { stick = 1, dpad = 1, a = 1, b = 1, x = 0.62, y = 1.45, z = 2.2, start = 1, l = 2.0, r = 2.0 }

M.SCALE_MIN, M.SCALE_MAX, M.SCALE_STEP = 0.5, 2.0, 0.1
M.ALPHA_MIN, M.ALPHA_MAX, M.ALPHA_STEP = 0.15, 1.0, 0.05
M.ALPHA_DEFAULT = 0.70 -- (user 2026-12-31: 70 %, as core/TouchControls; was 0.75)
-- the smallest a control may draw, in LÖVE units (a fingertip; Apple / Android guidance ~44-48)
M.MIN_PX = 40

-- defaults: { anchor, dx, dy, size }: the centre is the anchor corner / edge of the rect ("bl" bottom left, "br",
-- "bc" bottom centre, "tl", "tr") plus (dx, dy) in SHORT-EDGE units, so the clusters keep their shape on any aspect
-- (a phone, a 4:3 tablet); size = the art's width as a fraction of the short edge. A moved control is saved as a
-- fraction of the rect instead (the editor).
M.DEFAULTS = {
  landscape = {
    stick = { "bl", 0.24, -0.30, 0.30 }, dpad = { "bl", 0.52, -0.12, 0.16 },
    a = { "br", -0.36, -0.30, 0.20 }, b = { "br", -0.56, -0.15, 0.12 },
    x = { "br", -0.16, -0.38, 0.11 }, y = { "br", -0.38, -0.56, 0.17 },
    z = { "br", -0.14, -0.70, 0.15 }, start = { "bc", 0, -0.10, 0.09 },
    l = { "tl", 0.15, 0.13, 0.22 }, r = { "tr", -0.15, 0.13, 0.22 },
  },
  portrait = {
    stick = { "bl", 0.25, -0.42, 0.34 }, dpad = { "bl", 0.25, -0.13, 0.17 },
    a = { "br", -0.26, -0.36, 0.23 }, b = { "br", -0.50, -0.18, 0.14 },
    x = { "br", -0.04, -0.45, 0.12 }, y = { "br", -0.26, -0.62, 0.18 },
    z = { "br", -0.08, -0.80, 0.16 }, start = { "bc", 0, -0.05, 0.10 },
    l = { "bl", 0.15, -0.80, 0.26 }, r = { "br", -0.30, -0.80, 0.26 },
  },
}

-- a default centre (LÖVE units) for the rect
function M.defaultCenter(def, ox, oy, sw, sh)
  local short = math.min(sw, sh)
  local an = def[1]
  local x = an:sub(2, 2) == "l" and ox or (an:sub(2, 2) == "r" and ox + sw or ox + sw / 2)
  local y = an:sub(1, 1) == "t" and oy or oy + sh
  return x + def[2] * short, y + def[3] * short
end

local function clamp(v, a, b) if type(v) ~= "number" or v ~= v then return nil end return math.max(a, math.min(b, v)) end

-- ---- the document ----------------------------------------------------------------------------
function M.emptyProfile() return { enabled = true, haptics = false, inherit = false, layouts = { portrait = {}, landscape = {} } } end

function M.defaults()
  local d = { version = M.VERSION, profiles = {} }
  d.profiles.colosseum = M.emptyProfile()
  d.profiles.plus = M.emptyProfile()
  d.profiles.plus.inherit = true
  return d
end

local function normControl(c)
  if type(c) ~= "table" then return nil end
  local o = {}
  o.x = clamp(c.x, 0, 1)
  o.y = clamp(c.y, 0, 1)
  if not (o.x and o.y) then o.x, o.y = nil, nil end
  o.s = clamp(c.s, M.SCALE_MIN, M.SCALE_MAX)
  o.a = clamp(c.a, M.ALPHA_MIN, M.ALPHA_MAX)
  o.hidden = c.hidden == true or nil
  if not (o.x or o.s or o.a or o.hidden) then return nil end
  return o
end

function M.normalize(doc)
  local d = M.defaults()
  if type(doc) ~= "table" or type(doc.profiles) ~= "table" then return d end
  for _, p in ipairs(M.PROFILES) do
    local src = doc.profiles[p]
    if type(src) == "table" then
      local dst = d.profiles[p]
      dst.enabled = src.enabled ~= false
      dst.haptics = src.haptics == true
      if p == "plus" then dst.inherit = src.inherit ~= false end
      for _, o in ipairs(M.ORIENTATIONS) do
        local lay = type(src.layouts) == "table" and src.layouts[o]
        if type(lay) == "table" then
          for _, name in ipairs(M.CONTROLS) do dst.layouts[o][name] = normControl(lay[name]) end
        end
      end
    end
  end
  return d
end

-- the profile in force for a game (a COLOSSEUM+ profile that inherits answers with the COLOSSEUM one)
function M.profile(doc, name)
  local p = doc.profiles[name] or doc.profiles.colosseum
  if name == "plus" and p.inherit then return doc.profiles.colosseum, "colosseum" end
  return p, name
end

function M.orientationFor(w, h) return (w or 0) > (h or 0) and "landscape" or "portrait" end

-- one control's rect: { cx, cy, w, h, size, alpha, hidden } in LÖVE units for the rect (ox, oy, sw, sh)
function M.control(prof, orient, name, ox, oy, sw, sh)
  local def = M.DEFAULTS[orient][name]
  local saved = prof and prof.layouts and prof.layouts[orient] and prof.layouts[orient][name] or {}
  local short = math.min(sw, sh)
  local w = math.max(M.MIN_PX, def[4] * short * (saved.s or 1))
  local h = w / (M.ASPECT[name] or 1)
  if h < M.MIN_PX * 0.55 then h = M.MIN_PX * 0.55 end
  local dx, dy = M.defaultCenter(def, ox, oy, sw, sh)
  local cx = saved.x and (ox + saved.x * sw) or dx
  local cy = saved.y and (oy + saved.y * sh) or dy
  -- kept inside the rect
  cx = math.max(ox + w / 2, math.min(ox + sw - w / 2, cx))
  cy = math.max(oy + h / 2, math.min(oy + sh - h / 2, cy))
  return { name = name, cx = cx, cy = cy, w = w, h = h, alpha = saved.a or M.ALPHA_DEFAULT, hidden = saved.hidden == true,
    scale = saved.s or 1 }
end

function M.layout(prof, ox, oy, sw, sh)
  local orient = M.orientationFor(sw, sh)
  local out = { orientation = orient, list = {} }
  for _, name in ipairs(M.CONTROLS) do
    local c = M.control(prof, orient, name, ox, oy, sw, sh)
    out[name] = c
    out.list[#out.list + 1] = c
  end
  return out
end

-- editing (all on the profile's orientation bucket); ensure: the bucket entry for a control
local function entry(prof, orient, name)
  prof.layouts[orient] = prof.layouts[orient] or {}
  local e = prof.layouts[orient][name]
  if not e then e = {}; prof.layouts[orient][name] = e end
  return e
end
function M.setCenter(prof, orient, name, fx, fy)
  local e = entry(prof, orient, name)
  e.x, e.y = clamp(fx, 0, 1), clamp(fy, 0, 1)
end
function M.nudgeScale(prof, orient, name, d)
  local e = entry(prof, orient, name)
  e.s = clamp((e.s or 1) + d, M.SCALE_MIN, M.SCALE_MAX)
  if math.abs(e.s - 1) < 1e-6 then e.s = nil end
  return e.s or 1
end
function M.nudgeAlpha(prof, orient, name, d)
  local e = entry(prof, orient, name)
  e.a = clamp((e.a or M.ALPHA_DEFAULT) + d, M.ALPHA_MIN, M.ALPHA_MAX)
  return e.a
end
function M.toggleHidden(prof, orient, name)
  local e = entry(prof, orient, name)
  e.hidden = (not e.hidden) or nil
  return e.hidden == true
end
-- every control's opacity at once (the editor's "ALL" opacity)
function M.nudgeAllAlpha(prof, orient, d)
  for _, name in ipairs(M.CONTROLS) do M.nudgeAlpha(prof, orient, name, d) end
end
function M.resetOrientation(prof, orient) prof.layouts[orient] = {} end
-- a profile stops inheriting: it starts as a copy of the COLOSSEUM one
function M.detach(doc, name)
  local p = doc.profiles[name]
  if not (p and p.inherit) then return p end
  local src = doc.profiles.colosseum
  p.inherit = false
  p.enabled, p.haptics = src.enabled, src.haptics
  p.layouts = { portrait = {}, landscape = {} }
  for _, o in ipairs(M.ORIENTATIONS) do
    for name, c in pairs(src.layouts[o] or {}) do
      local cc = {}
      for k, v in pairs(c) do cc[k] = v end
      p.layouts[o][name] = cc
    end
  end
  return p
end

-- ---- file ---------------------------------------------------------------------------------------
local function ser(v, ind)
  if type(v) == "table" then
    local keys = {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local out = { "{" }
    for _, k in ipairs(keys) do
      out[#out + 1] = ind .. "  " .. ("[%q] = "):format(tostring(k)) .. ser(v[k], ind .. "  ") .. ","
    end
    out[#out + 1] = ind .. "}"
    return table.concat(out, "\n")
  elseif type(v) == "number" then return ("%.4f"):format(v)
  elseif type(v) == "string" then return ("%q"):format(v)
  else return tostring(v) end
end
function M.encode(doc) return "return " .. ser(doc, "") .. "\n" end
function M.decode(text)
  if type(text) ~= "string" then return nil end
  local fn = (loadstring or load)(text, "=colosseum_touch", "t", {})
  if not fn then return nil end
  if setfenv then setfenv(fn, {}) end
  local ok, t = pcall(fn)
  return ok and type(t) == "table" and t or nil
end

local current
function M.fs() return love and love.filesystem end
function M.load(force)
  if current and not force then return current end
  local doc
  local f = M.fs()
  if f and f.getInfo and f.getInfo(M.PATH) then
    local ok, text = pcall(f.read, M.PATH)
    if ok then doc = M.decode(text) end
  end
  current = M.normalize(doc)
  return current
end
function M.doc() return M.load() end
function M.save()
  local f = M.fs()
  if not (f and f.write and current) then return false end
  return (pcall(f.write, M.PATH, M.encode(current)))
end
function M._reset(doc) current = doc and M.normalize(doc) or nil end

return M
