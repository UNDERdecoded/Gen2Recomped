-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FIELD MENU'S FLOW FROM THE GAME'S CODE (round 12), over field/FieldBag
-- (installed last: after FieldSkin, FieldGadget and FieldWindows).
--
-- start.dol's field menu is the function at 0x8000D710 (FORMATS.md "The
-- field menu's code"). What it does, in order, and what the port does:
--
--   OPEN: the field darkens - a value ramps 0 -> 50 over 20 frames
--     (0x8010206C; the screen is multiplied by 255 - 255 * v / 100, i.e. to
--     half brightness: 0x801093C8 draws the full-screen quad); the music
--     drops (0x801661D0 (0x55, 500 ms): no audio yet); window 0x41 (0x109
--     once flag 0x8AE is set) is RUN as a task at its own place, the right
--     edge: its open animation (1) + the chosen button's (0x10), the window
--     code's open sound.
--   A CHOICE closes the window AT ONCE (0x80102510: the instance's close
--     flag; its close animation plays while the next page starts - nothing
--     waits for it) and then, by the chosen index:
--       0 POKeMON  the party menu: a DOL function (0x8001BDF4) of 2D windows
--                  (0x63, 0x6B, 0x6C, 0x6D, 0x108, 0x10F) - NO 3D model
--       1 P*DA     scene 0x392 (common_rel's scene table: archive 0x17 =
--                  pda_menu); its script calls native 27, the ONLY code that
--                  loads pda_00 (the 3D device): the device's clip runs from
--                  frame 0, then the P*DA's windows appear (field/FieldGadget)
--       2 ITEMS    scene 0x38F (archive 0x14 = pocket_menu: no model in it;
--                  no menu code loads one) - NO 3D model
--       3 EXIT / B leave
--     When the page returns, the loop runs window 0x41 AGAIN (its open
--     animation once more); the field stays dark in between.
--   LEAVE: the window's close (animation 7), the darkness ramps back to 0
--     over the same 20 frames, the music comes back.
--   SOUNDS (counted: no audio yet): a window row's byte 0 & 7 picks one of
--     common_rel's sound sets (ColosseumTables); the window code plays the
--     set's open / close / cursor / decide / cancel ids (window 0x41: set 1).
--
-- So the gadget belongs to the P*DA only: field/FieldGadget.MODE "pda" is
-- the default (MODE "all", round 10's user choice, stays as an option).

local GameUi = require("src.colosseum.field.GameUi")
local GameWindows = require("src.colosseum.field.GameWindows")

local MF = {}
MF.DIM_TO = 50          -- 0x8010206C's target (-0x68DC(r2))
MF.DIM_FRAMES = 20      -- its length: 20 / the frame rate
MF.FPS = 60
MF.MENU_WINDOW = 0x41
MF.CLOSE_ANIM, MF.OPEN_ANIM, MF.PICK = 7, 1, 0x10
MF.TABLES = "data/generated/colosseum_tables.lua"
MF.SOUND_SET = 1        -- window 0x41's byte 0 & 7 (read at run time when the layout has it)
MF.FALLBACK = { open = 0, close = 0, move = 0, decide = 0, cancel = 0 }

local AK = { ["return"] = true, space = true, z = true, kpenter = true }

-- the cache's tables (nil without them: older caches)
function MF.tables(field)
  if not field then return nil end
  if field.colTables ~= nil then return field.colTables or nil end
  local ok, doc = pcall(field.cache.loadLua, field.cache, MF.TABLES)
  field.colTables = ok and type(doc) == "table" and doc or false
  return field.colTables or nil
end

-- the dim value at time t of a ramp { from, to, t0 }
function MF.dimAt(r, now)
  if not r then return 0 end
  local k = math.max(0, math.min(1, (now - r.t0) * MF.FPS / MF.DIM_FRAMES))
  return r.from + (r.to - r.from) * k
end
-- the multiply colour for a dim value (0x801093C8: 255 - 255 * v / 100, truncated)
function MF.shade(v) return math.floor(255 - 255 * v / 100) / 255 end

function MF.install(B)
  local oOpen, oClose, oKey, oDraw, oHud = B.open, B.close, B.keypressed, B.draw, B.hudLine

  local function flow(self)
    local f = self.flow
    if not f then
      f = { sounds = {}, soundN = 0, last = nil, prev = nil, prevKind = nil, opened = 0, returns = 0, leaving = nil }
      self.flow = f
    end
    return f
  end

  local function now() return love and love.timer and love.timer.getTime() or os.clock() end

  local function soundSet(self)
    local doc = MF.tables(self.f)
    local set = MF.SOUND_SET
    local W = GameWindows.get(self.f)
    local w = W and W:window(MF.MENU_WINDOW)
    if w and type(w.f) == "number" then set = math.floor(w.f / 256) % 8 end -- byte 0 of the u16
    return doc and doc.soundSets and doc.soundSets[set] or MF.FALLBACK
  end
  local function sound(self, what)
    local fl = flow(self)
    local id = soundSet(self)[what] or 0
    fl.sounds[what] = (fl.sounds[what] or 0) + 1
    fl.soundN = fl.soundN + 1
    fl.last = ("%s 0x%x"):format(what, id)
    if id > 0 then pcall(require("src.colosseum.ColosseumAudio").play, id, self.f and self.f.cache) end -- round 14
  end

  local function ramp(self, to)
    local fl = flow(self)
    local t = now()
    fl.dim = { from = MF.dimAt(fl.dim, t), to = to, t0 = t }
  end

  -- the field menu's window leaves: its close animation on its last state
  local function leave(self, menuUi)
    local st = menuUi and menuUi.fw
    local W = GameWindows.get(self.f)
    if not (st and st.obj and W and W:window(MF.MENU_WINDOW)) then return end
    st.players = {}
    st.players.win = GameWindows.player(W.doc, MF.CLOSE_ANIM, st.obj)
    flow(self).leaving = { st = st, sel = menuUi.sel, t = 0 }
    menuUi.fw = nil -- the next run of the window starts fresh (open animation again)
  end

  -- what changed since the last look: sounds, the window's runs, the dim
  local function sync(self, key)
    local fl = flow(self)
    key = key or fl.key
    local u = self.ui
    if u == fl.prev then return end
    local pk = fl.prevKind
    local prevUi = fl.prev
    local kind = u and u.kind
    if pk == "menu" and kind ~= "menu" then
      if kind == nil and key and not AK[key] then sound(self, "cancel") else sound(self, "decide") end
      sound(self, "close")
      leave(self, prevUi)
    end
    if kind == "menu" and pk ~= "menu" then
      if pk == nil then fl.opened = fl.opened + 1 else fl.returns = fl.returns + 1 end
      if u.fw then u.fw = nil end -- run again: open animation 1 + the chosen button's 0x10
      sound(self, "open")
    end
    if kind and not pk then ramp(self, MF.DIM_TO) end
    if not kind and pk then ramp(self, 0) end
    fl.prev, fl.prevKind = u, kind
  end

  function B:open()
    local ok = oOpen(self)
    if ok then sync(self) end
    return ok
  end

  function B:close()
    oClose(self)
    sync(self)
  end

  function B:keypressed(key)
    sync(self)
    local u = self.ui
    local before = u and u.kind == "menu" and u.sel
    flow(self).key = key -- (a close inside oKey syncs with it)
    local r = oKey(self, key)
    flow(self).key = nil
    if before and self.ui == u and u.sel ~= before then sound(self, "move") end
    sync(self, key)
    return r
  end

  local function drawLeaving(self, L)
    local fl = flow(self)
    local lv = fl.leaving
    if not lv then return end
    local W = GameWindows.get(self.f)
    local ui = GameUi.get(self.f)
    if not (W and ui) then fl.leaving = nil; return end
    local dt = love.timer.getDelta()
    local busy = false
    for k, p in pairs(lv.st.players) do
      local obj = k == "win" and lv.st.obj or lv.st.els[k]
      if obj and GameWindows.advance(p, obj, dt) >= 0 and not p.done then busy = true end
    end
    lv.t = lv.t + dt
    ui:begin(L)
    W:drawWindow(ui, MF.MENU_WINDOW, { win = lv.st.obj, els = lv.st.els, label = function(el, k)
      if math.floor(el.e.f / 0x80) % 2 == 0 then return nil end
      local FW = require("src.colosseum.field.FieldWindows")
      return W:label(el.e.m, ui, 1), k == lv.sel and FW.TEXT_ON or FW.TEXT_OFF, 1
    end })
    ui:finish()
    if not busy or lv.t > 1 then fl.leaving = nil end
  end

  function B:draw(L)
    sync(self)
    local fl = flow(self)
    local v = MF.dimAt(fl.dim, now())
    if v > 0 then
      local g = love.graphics
      local c = MF.shade(v)
      g.push("all")
      g.origin()
      g.setBlendMode("multiply", "premultiplied")
      g.setColor(c, c, c, 1)
      g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
      g.pop()
    end
    fl.dimV = v
    oDraw(self, L)
    -- the field menu's close plays over the next page's start (nothing waits for it)
    drawLeaving(self, L)
  end

  function B:hudLine()
    local fl = flow(self)
    local s = oHud and oHud(self) or ""
    return s .. ("  flow dim %.0f opens %d returns %d se %d (%s)"):format(fl.dimV or 0, fl.opened, fl.returns, fl.soundN, fl.last or "-")
  end
end

return MF
