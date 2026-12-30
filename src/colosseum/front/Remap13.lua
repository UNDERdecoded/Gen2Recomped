-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- BUTTON MAPPING FOR THE COLOSSEUM PORT (front round 13, a user request).
--
-- The port's screens read ONE vocabulary: SDL gamepad button names (a, b, x,
-- y, start, back, leftshoulder, rightshoulder, leftstick, rightstick), the
-- trigger AXES (triggerleft / triggerright: the camera zoom, the bike's
-- brake / throttle) and a set of keys (Enter = A, Backspace = B, M = START,
-- Q / E = L / R pages, Tab = SELECT, - / = zoom; ColoPadInput's list). This
-- module is the one table that says which PHYSICAL control produces which of
-- those "functions", per device:
--
--   pad    function -> the pad button / trigger that makes it (a permutation:
--          binding one swaps with the function that had it, so nothing is
--          ever left without a button and no button does two things)
--   key    function -> one key (or none). A function whose port key exists
--          (A = Enter ...) is sent as that key; one with no port key (X, Y,
--          Z) is sent as a press of the touch/virtual pad's button. Binding a
--          key another function has swaps them. The arrows / WASD (walking),
--          Escape and F1-F12 are not bindable; the secondary keys (Space / Z
--          = A, Escape / X = B, PageUp / PageDown) keep working as before.
--   touch  function -> the on-screen button that makes it (or none); swaps
--          like the others.
--
-- Defaults are the port's behaviour before this round (coordinator 2026-12-18:
-- both triggers only zoom - L out, R in; L3 = quick chat, R3 = LINK).
-- Saved per user in the save dir: colosseum_buttons.lua (plain data).
-- Pure: no love.graphics; love.filesystem only in load / save.

local M = {}
M.PATH = "colosseum_buttons.lua"
M.VERSION = 1

-- the functions, in the screen's order: id = the port's name for it
M.FUNCS = {
  { id = "a", label = "A", what = "Talk, choose, confirm." },
  { id = "b", label = "B", what = "Cancel, back, close." },
  { id = "x", label = "X", what = "The X button (field moves, menus' extra page)." },
  { id = "y", label = "Y", what = "The Y button (field moves, FLY in HEART OF ORRE)." }, -- cprename1
  { id = "rightshoulder", label = "Z", what = "The Z button: next page in menus (the port's R BUTTON)." },
  { id = "start", label = "START", what = "Opens the menu; pauses." },
  { id = "triggerleft", label = "L TRIGGER", what = "Zoom the camera out (the bike's brake)." },
  { id = "triggerright", label = "R TRIGGER", what = "Zoom the camera in (the bike's throttle)." },
  { id = "leftshoulder", label = "L BUTTON", what = "Previous page in menus; undo a member pick." },
  { id = "back", label = "SELECT", what = "The port's developer bar (room tools)." },
  { id = "leftstick", label = "L-STICK CLICK", what = "Online: quick chat." },
  { id = "rightstick", label = "R-STICK CLICK", what = "Online: the LINK menu." },
}
M.BY_ID = {}
for i, f in ipairs(M.FUNCS) do f.order = i; M.BY_ID[f.id] = f end
M.TRIGGERS = { triggerleft = true, triggerright = true }

-- what the pad's physical controls are called on screen (an XInput-style pad; a GameCube adapter reports the same)
M.PAD_NAMES = { a = "A BUTTON", b = "B BUTTON", x = "X BUTTON", y = "Y BUTTON", start = "START", back = "BACK / SELECT",
  leftshoulder = "LB", rightshoulder = "RB", triggerleft = "LT", triggerright = "RT", leftstick = "L3", rightstick = "R3" }
M.PAD_ORDER = { "a", "b", "x", "y", "rightshoulder", "start", "triggerleft", "triggerright", "leftshoulder", "back", "leftstick", "rightstick" }

-- the touch layout's buttons (front/TouchLayout13) and their names
M.TOUCH_ORDER = { "a", "b", "x", "y", "z", "start", "l", "r" }
M.TOUCH_NAMES = { a = "A (GREEN)", b = "B (RED)", x = "X", y = "Y", z = "Z", start = "START", l = "L TRIGGER", r = "R TRIGGER" }

-- the port's own key for a function (what a bound key is sent as); false = none (sent as a pad press)
M.PORT_KEY = { a = "return", b = "backspace", x = false, y = false, rightshoulder = "e", start = "m",
  triggerleft = "-", triggerright = "=", leftshoulder = "q", back = "tab", leftstick = "y", rightstick = "l" }

M.DEFAULT_TOUCH = { a = "a", b = "b", x = "x", y = "y", rightshoulder = "z", start = "start",
  triggerleft = "l", triggerright = "r", leftshoulder = false, back = false, leftstick = false, rightstick = false }

-- keys that never take a function (walking, the system keys)
M.RESERVED = { up = true, down = true, left = true, right = true, w = true, a = true, s = true, d = true, escape = true,
  lshift = true, rshift = true, lctrl = true, rctrl = true, lalt = true, ralt = true, lgui = true, rgui = true }
for i = 1, 12 do M.RESERVED["f" .. i] = true end
function M.keyBindable(k) return type(k) == "string" and k ~= "" and not M.RESERVED[k] end

-- ---- the document ------------------------------------------------------------------------------
function M.defaults()
  local d = { version = M.VERSION, pad = {}, key = {}, touch = {} }
  for _, f in ipairs(M.FUNCS) do
    d.pad[f.id] = f.id
    d.key[f.id] = M.PORT_KEY[f.id]
    d.touch[f.id] = M.DEFAULT_TOUCH[f.id]
  end
  return d
end

local function isPerm(pad)
  local seen = {}
  for _, f in ipairs(M.FUNCS) do
    local p = pad[f.id]
    if type(p) ~= "string" or not M.PAD_NAMES[p] or seen[p] then return false end
    seen[p] = true
  end
  return true
end

-- a saved document made safe: unknown values dropped, duplicates resolved to the defaults
function M.normalize(doc)
  local d = M.defaults()
  if type(doc) ~= "table" then return d end
  if type(doc.pad) == "table" then
    local pad = {}
    for _, f in ipairs(M.FUNCS) do pad[f.id] = doc.pad[f.id] end
    if isPerm(pad) then d.pad = pad end
  end
  if type(doc.key) == "table" then
    local used = {}
    for _, f in ipairs(M.FUNCS) do
      local k = doc.key[f.id]
      if k == false then d.key[f.id] = false
      elseif M.keyBindable(k) and not used[k] then d.key[f.id] = k end
    end
    -- two functions on one key after the merge: the later one loses it
    for _, f in ipairs(M.FUNCS) do
      local k = d.key[f.id]
      if k then if used[k] then d.key[f.id] = false else used[k] = true end end
    end
  end
  if type(doc.touch) == "table" then
    local used = {}
    for _, f in ipairs(M.FUNCS) do
      local t = doc.touch[f.id]
      if t == false then d.touch[f.id] = false
      elseif type(t) == "string" and M.TOUCH_NAMES[t] then d.touch[f.id] = t end
    end
    for _, f in ipairs(M.FUNCS) do
      local t = d.touch[f.id]
      if t then if used[t] then d.touch[f.id] = false else used[t] = true end end
    end
  end
  return d
end

-- bind: device "pad" | "key" | "touch", function id, source. Returns ok, the function it swapped with (or nil), why-not
function M.bind(doc, device, fid, src)
  if not M.BY_ID[fid] then return false, nil, "no such function" end
  local tab = doc[device]
  if type(tab) ~= "table" then return false, nil, "no such device" end
  if device == "pad" and not M.PAD_NAMES[src] then return false, nil, "not a pad button" end
  if device == "key" and src ~= false and not M.keyBindable(src) then return false, nil, "that key is kept for walking / the system" end
  if device == "touch" and src ~= false and not M.TOUCH_NAMES[src] then return false, nil, "not a touch button" end
  if tab[fid] == src then return true, nil end
  local other
  if src then for _, f in ipairs(M.FUNCS) do if f.id ~= fid and tab[f.id] == src then other = f.id end end end
  if device == "pad" and not other then return false, nil, "not a pad button" end
  if other then tab[other] = tab[fid] end
  tab[fid] = src
  return true, other
end

-- step a function's source through the device's list (left / right on the screen), swapping on conflict
function M.cycle(doc, device, fid, dir)
  local list
  if device == "pad" then list = M.PAD_ORDER
  elseif device == "touch" then list = { false }; for _, t in ipairs(M.TOUCH_ORDER) do list[#list + 1] = t end
  else
    list = { false }
    local seen = {}
    for _, f in ipairs(M.FUNCS) do local k = M.PORT_KEY[f.id]; if k and not seen[k] then seen[k] = true; list[#list + 1] = k end end
    for _, k in ipairs({ "c", "f", "j", "k", "u", "i", "o", "p", "z", "x", "space" }) do if not seen[k] then seen[k] = true; list[#list + 1] = k end end
  end
  local cur = doc[device][fid]
  local at = 1
  for i, v in ipairs(list) do if v == cur then at = i end end
  at = ((at - 1 + (dir or 1)) % #list) + 1
  return M.bind(doc, device, fid, list[at])
end

function M.resetDevice(doc, device)
  local d = M.defaults()
  doc[device] = d[device]
end

function M.isDefault(doc, device)
  local d = M.defaults()
  for _, f in ipairs(M.FUNCS) do if doc[device][f.id] ~= d[device][f.id] then return false end end
  return true
end

-- how a source shows on the screen
function M.sourceName(device, src)
  if not src then return "-" end
  if device == "pad" then return M.PAD_NAMES[src] or tostring(src) end
  if device == "touch" then return M.TOUCH_NAMES[src] or tostring(src) end
  local names = { ["return"] = "ENTER", backspace = "BACKSPACE", space = "SPACE", tab = "TAB", ["-"] = "-", ["="] = "=" }
  return names[src] or tostring(src):upper()
end

-- ---- the translation tables (rebuilt on every change) ---------------------------------------------
-- M.t = { padFn = {physical -> function}, keyFn = {key -> function}, keyDefault = {port key -> function},
--         touchFn = {touch button -> function}, padIdentity, keyIdentity }
function M.tables(doc)
  local t = { padFn = {}, keyFn = {}, keyDefault = {}, touchFn = {}, padOf = {}, keyOf = {} }
  t.padIdentity = true
  for _, f in ipairs(M.FUNCS) do
    local p = doc.pad[f.id]
    t.padFn[p] = f.id
    t.padOf[f.id] = p
    if p ~= f.id then t.padIdentity = false end
    local k = doc.key[f.id]
    if k then t.keyFn[k] = f.id; t.keyOf[f.id] = k end
    local pk = M.PORT_KEY[f.id]
    if pk then t.keyDefault[pk] = f.id end
    local tb = doc.touch[f.id]
    if tb then t.touchFn[tb] = f.id end
  end
  t.keyIdentity = M.isDefault(doc, "key")
  return t
end

-- a pad button / trigger pressed -> the function it makes (the same name when nothing is remapped)
function M.padFunction(t, physical)
  return (t and t.padFn[physical]) or physical
end

-- a key event -> what to send: "key", portKey | "pad", function | "pass" | "none"
function M.keyAction(t, key)
  if not t or t.keyIdentity then return "pass" end
  local f = t.keyFn[key]
  if f then
    local pk = M.PORT_KEY[f]
    if pk then return "key", pk end
    return "pad", f
  end
  if t.keyDefault[key] then return "none" end -- a port key whose function moved elsewhere
  return "pass"
end

-- love.keyboard.isDown(k) as the game means it: k is a port key -> is that function's bound key down?
function M.keyDown(t, rawDown, k)
  if not t or t.keyIdentity then return rawDown(k) end
  local f = t.keyDefault[k]
  if not f then
    if t.keyFn[k] then return false end -- the key now makes another function; its old meaning (if any) is not polled
    return rawDown(k)
  end
  local b = t.keyOf[f]
  return b and rawDown(b) or false
end

-- ---- the live document ------------------------------------------------------------------------------
local current
M.listeners = {}
function M.fs() return love and love.filesystem end

local function encode(doc)
  local out = { "return {", ("  version = %d,"):format(M.VERSION) }
  for _, dev in ipairs({ "pad", "key", "touch" }) do
    out[#out + 1] = ("  %s = {"):format(dev)
    for _, f in ipairs(M.FUNCS) do
      local v = doc[dev][f.id]
      out[#out + 1] = ("    %s = %s,"):format(f.id, v == false and "false" or ("%q"):format(v))
    end
    out[#out + 1] = "  },"
  end
  out[#out + 1] = "}"
  return table.concat(out, "\n") .. "\n"
end
M.encode = encode

function M.decode(text)
  if type(text) ~= "string" then return nil end
  local fn = (loadstring or load)(text, "=colosseum_buttons", "t", {})
  if not fn then return nil end
  if setfenv then setfenv(fn, {}) end
  local ok, t = pcall(fn)
  return ok and type(t) == "table" and t or nil
end

function M.load(force)
  if current and not force then return current end
  local doc
  local f = M.fs()
  if f and f.getInfo and f.getInfo(M.PATH) then
    local ok, text = pcall(f.read, M.PATH)
    if ok then doc = M.decode(text) end
  end
  current = M.normalize(doc)
  M.t = M.tables(current)
  return current
end
function M.doc() return M.load() end
function M.changed()
  if current then M.t = M.tables(current) end
  for _, fn in ipairs(M.listeners) do pcall(fn) end
end
function M.save()
  local f = M.fs()
  M.changed()
  if not (f and f.write and current) then return false end
  return (pcall(f.write, M.PATH, encode(current)))
end
function M._reset(doc) current = doc and M.normalize(doc) or nil; M.t = current and M.tables(current) or nil end

return M
