-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- KEYBOARD FOR THE LAUNCHER'S COLOSSEUM GRAPHICS ROWS (graphics round 8).
--
-- The launcher's settings drawer is pointer driven (a pad drives it with the
-- launcher's own virtual cursor: D-pad / stick move it, A clicks). A keyboard
-- had no way in at all. With Colosseum imported, this gives the Colosseum
-- GRAPHICS rows (GfxOptions.launcherRows) a keyboard focus, through one
-- "-- gfx" line at the top of RomImporter:keypressed:
--   * F10 opens the settings drawer (or, when it is open, jumps to the
--     Colosseum rows) and focuses the first Colosseum row;
--   * while a Colosseum row has the focus: Up / Down (W / S) move it,
--     Left / Right (A / D) step the value, Enter / Space step forward or run
--     RESET TO PRESET, Escape closes the drawer, Tab / F10 drop the focus;
--   * the focused row is shown with the launcher's own pad cursor (placed on
--     the row's value) and kept inside the drawer by scrolling it.
-- Only the drawer's state fields are read / set (settingsOpen, settingsScroll,
-- settingsRowRects, _settingsMax, _padCursor); the steps go through the
-- launcher's own _stepSetting / _settingsAction, so they save and refresh as
-- a click does. No game data here.

local K = {}

K.focus = nil -- the focused row's id: gfxId, or "reset"

local function idOf(entry)
  if not entry then return nil end
  if entry.scope == "coloGfx" then return entry.gfxId or (entry.row and entry.row.id) end
  if entry.action == "coloGfx" and entry.gfxReset then return "reset" end
  return nil
end

-- the Colosseum rows as drawn last frame: { { id, rect, entry }, ... } in screen order
function K.rows(ri)
  local out = {}
  for _, r in ipairs(ri and ri.settingsRowRects or {}) do
    local id = idOf(r.entry)
    if id then out[#out + 1] = { id = id, rect = r, entry = r.entry } end
  end
  return out
end

local function indexOf(list, id)
  for i, r in ipairs(list) do if r.id == id then return i end end
  return nil
end

-- open the drawer the way the gear button does
function K.openDrawer(ri)
  ri.settingsOpen = true
  ri._settingsPress = nil
  ri.settingsScroll = 0
  ri.settingsPage = nil
  ri.settingsGen = nil
  ri.settingsNotice = nil
  ri._settingsRowCache = nil
end

-- the focused row on screen: scroll the drawer so it is inside, put the pad cursor on its value
function K.show(ri)
  local list = K.rows(ri)
  local i = indexOf(list, K.focus)
  if not i then return false end
  local rr = list[i].rect
  local v = rr.value or rr.right or rr.left
  if not v then return false end
  local band = v.clipY
  if band then
    local top, bot = band[1], band[2]
    local d = 0
    if v.y < top + 4 then d = v.y - top - 4
    elseif v.y + v.height > bot - 4 then d = v.y + v.height - bot + 4 end
    if d ~= 0 then
      ri.settingsScroll = math.max(0, math.min(ri._settingsMax or 0, (ri.settingsScroll or 0) + d))
      K.pendingShow = true -- the rects move at the next draw
    end
  end
  if ri._padCursor then
    ri._padCursor.x = v.x + v.width - 24
    ri._padCursor.y = v.y + v.height / 2
    ri._padCursorActive = true
  end
  return true
end

-- every frame from keypressed only; the rects of the drawer are rebuilt by draw, so a focus set before
-- the drawer was ever drawn is resolved at the next key (or update via K.update)
function K.update(ri)
  if K.focus and K.pendingShow and ri and ri.settingsOpen then
    K.pendingShow = false
    K.show(ri)
  end
end

local MOVE = { up = -1, w = -1, down = 1, s = 1 }
local STEP = { left = -1, a = -1, right = 1, d = 1 }

-- the launcher object's update also places the cursor once the drawer has been drawn (an instance
-- wrap made on the first key, so no second hook line)
local function wrapUpdate(ri)
  if ri._gfxKeysWrapped or type(ri.update) ~= "function" then return end
  ri._gfxKeysWrapped = true
  local o = ri.update
  ri.update = function(self, dt, ...)
    local r = o(self, dt, ...)
    pcall(K.padScroll, self, dt)
    if K.focus then
      if K.focus == "pending" then
        local list = K.rows(self)
        if list[1] then K.focus = list[1].id; K.pendingShow = true end
      end
      pcall(K.update, self)
    end
    return r
  end
  -- the sidebar layout (LauncherSidebar) lets Enter / Space through only on a game's own page; while a
  -- Colosseum row has the focus they reach this module first (an instance field over the class method)
  if type(ri.keypressed) == "function" and rawget(ri, "keypressed") == nil then
    local ok = ri.keypressed
    ri.keypressed = function(self, key, ...)
      if K.focus and self.settingsOpen and (key == "return" or key == "kpenter" or key == "space") then
        local okK, used = pcall(K.keypressed, self, key)
        if okK and used then return end
      end
      return ok(self, key, ...)
    end
  end
end

-- a pad's right stick scrolls the settings list (the drawer, or the sidebar's Settings page, which
-- scroll by settingsScroll; the launcher's own right-stick code moves only the page scroll), with the
-- launcher's sign and speed (RomImporter:_updatePadCursor: step = -righty * 480 * dt)
K.PAD_DEAD = 0.25
function K.padScroll(ri, dt)
  local ry = ri._padAxis and ri._padAxis.righty or 0
  if math.abs(ry) <= K.PAD_DEAD then return end
  if not (ri.settingsOpen or (ri.sidebarMode and ri.section == "settings")) then return end
  ri.settingsScroll = math.max(0, math.min(ri._settingsMax or 0, (ri.settingsScroll or 0) - ry * 480 * (dt or 0)))
end

-- installed from GfxOptions.launcherRows (the rows are built when the settings show): pads get the
-- scroll and the cursor placement without a key having been pressed first
function K.install(ri)
  if ri then pcall(wrapUpdate, ri) end
end

-- returns true when the key was used
function K.keypressed(ri, key)
  if not (ri and ri.ready and ri.ready.colosseum) then return false end
  pcall(wrapUpdate, ri)
  K.update(ri)
  if key == "f10" then
    if not ri.settingsOpen then K.openDrawer(ri) end
    if K.focus then K.focus = nil; return true end
    local list = K.rows(ri)
    K.focus = list[1] and list[1].id or "pending"
    if list[1] then
      -- jump: the first Colosseum row to the drawer's top
      local v = list[1].rect.value
      if v and v.clipY then
        ri.settingsScroll = math.max(0, math.min(ri._settingsMax or 0, (ri.settingsScroll or 0) + (v.y - v.clipY[1] - 40)))
      end
      K.pendingShow = true
    else
      K.pendingShow = true
    end
    return true
  end
  if not ri.settingsOpen then K.focus = nil; return false end
  if not K.focus then return false end
  local list = K.rows(ri)
  if #list == 0 then K.focus = nil; return false end
  local i = indexOf(list, K.focus)
  if not i then i = 1; K.focus = list[1].id end
  if key == "escape" then
    K.focus = nil
    ri.settingsOpen = false
    ri._settingsPress = nil
    return true
  end
  if key == "tab" then K.focus = nil; return true end
  if MOVE[key] then
    i = math.max(1, math.min(#list, i + MOVE[key]))
    K.focus = list[i].id
    K.show(ri)
    return true
  end
  local e = list[i].entry
  if STEP[key] then
    if e.kind == "action" then ri:_settingsAction(e) else ri:_stepSetting(e, STEP[key]) end
    K.show(ri)
    return true
  end
  if key == "return" or key == "kpenter" or key == "space" then
    if e.kind == "action" then ri:_settingsAction(e) else ri:_stepSetting(e, 1) end
    K.show(ri)
    return true
  end
  return false
end

return K
