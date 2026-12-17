-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- NATIVE 182: WATCHING THE NEWS (tv round 1), from code (start.dol 0x801C9F5C).
--
-- The Outskirt Stand's first visit (its main function, story flag 987 clear)
-- and the common script's TV function (19: a TV's press-A plane) call it. Its
-- argument is not read. It locks the field (0x8012BCA4 .. 0x8012BBA8 at the
-- end) and, by story flags (the numbers below are the code's immediates):
--   * Shadow POKeMON 0x43 snagged (0x801EEAD0: the Shadow table row's +0x12
--     flag): the latest bulletin (index 4), no flag set;
--   * else flag 2778: set 2575, TV key 12, 3 s, message 17311, TV key 15,
--     message 17312, the channel pick (below), done;
--   * else flag 2779: set 1155, TV key 12, 3 s, message 17309, TV key 14,
--     message 17310, the channel pick, done;
--   * else the bulletin index: 1068 -> set 1069, 4; 2771 -> set 2568, 3;
--     2768 -> set 2567, 2; 2767 -> set 2566, 1; else set 2565, 0;
--     then the channel pick, 3 s (0x800D3088 frames / the frame rate, up to
--     the sdata2 3.0), message 17006 + index (0x80106698 kind 5: no speaker),
--     waited until it closes (0x801065B8).
-- The CHANNEL PICK (0x801CA358) calls native 171 with: 2778 -> 12 if 2575
-- else 11; 2779 -> 12 if 1155 else 11; 1068 -> 4 if 1069 else 3; 2771 -> 4
-- if 2568 else 3; 2768 -> 4 if 2567 else 3; 2767 -> 2 if 2566 else 1; else
-- set 2565, key 0. Returns 1.
-- The messages are the common message tables' (FieldImport's common text).
-- Not ported: the lock itself (the scene that calls it already holds the
-- field; the common TV function is not run by the port yet).

local M = {}

M.NATIVE = 182
M.WAIT = 3.0               -- sdata2 r2 - 0x5584
M.SHADOW_ROW = 0x43
M.MSG_BASE = 17006
M.stats = { runs = 0, messages = 0, missingText = 0 }

local function test(flags, id) return flags and flags.test and flags:test(id) or false end
local function set(flags, id) if flags and flags.set then flags:set(id, 1) end end

-- pure on the flag object: the channel pick (0x801CA358); may set 2565
function M.channel(flags)
  if test(flags, 2778) then return test(flags, 2575) and 12 or 11 end
  if test(flags, 2779) then return test(flags, 1155) and 12 or 11 end
  if test(flags, 1068) then return test(flags, 1069) and 4 or 3 end
  if test(flags, 2771) then return test(flags, 2568) and 4 or 3 end
  if test(flags, 2768) then return test(flags, 2567) and 4 or 3 end
  if test(flags, 2767) then return test(flags, 2566) and 2 or 1 end
  set(flags, 2565)
  return 0
end

-- pure on the flag object: the steps of one viewing (sets the flags the code sets first)
-- snagged67: Shadow POKeMON 0x43's snagged flag is set
function M.plan(flags, snagged67)
  if not snagged67 then
    if test(flags, 2778) then
      set(flags, 2575)
      return { { "tv", 12 }, { "wait", M.WAIT }, { "msg", 17311 }, { "tv", 15 }, { "msg", 17312 }, { "pick" } }
    end
    if test(flags, 2779) then
      set(flags, 1155)
      return { { "tv", 12 }, { "wait", M.WAIT }, { "msg", 17309 }, { "tv", 14 }, { "msg", 17310 }, { "pick" } }
    end
  end
  local ix
  if snagged67 then ix = 4
  elseif test(flags, 1068) then set(flags, 1069); ix = 4
  elseif test(flags, 2771) then set(flags, 2568); ix = 3
  elseif test(flags, 2768) then set(flags, 2567); ix = 2
  elseif test(flags, 2767) then set(flags, 2566); ix = 1
  else set(flags, 2565); ix = 0 end
  return { { "pick" }, { "wait", M.WAIT }, { "msg", M.MSG_BASE + ix } }
end

-- Shadow POKeMON 0x43's snagged flag (Shadow22Import's table), nil when unknown
function M.snagged67(f)
  if f._tvShadow == nil then
    local ok, v = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_shadow22.lua")
    f._tvShadow = ok and type(v) == "table" and v or false
  end
  local row = f._tvShadow and f._tvShadow.flags and f._tvShadow.flags[M.SHADOW_ROW]
  return row and row.snag and test(f.flags, row.snag) or false
end

-- start a viewing for a blocked VM thread
function M.start(f, vm, th)
  M.stats.runs = M.stats.runs + 1
  f._tvNews = { steps = M.plan(f.flags, M.snagged67(f)), i = 1, t = 0, vm = vm, th = th }
end

local function finish(f, n)
  f._tvNews = nil
  if n.vm and n.th and n.vm == (f.scripts and f.scripts.vm) then pcall(n.vm.resume, n.vm, n.th, 1) end
end

-- per frame (TvScreen's update wrapper)
function M.update(f, dt)
  local n = f._tvNews
  if not n then return end
  local TS = require("src.colosseum.video.TvScreen")
  for _ = 1, 16 do -- steps that take no time run in the same frame (capped)
    local s = n.steps[n.i]
    if not s then return finish(f, n) end
    if s[1] == "tv" then pcall(TS.native, f, s[2]); n.i = n.i + 1
    elseif s[1] == "pick" then local k = M.channel(f.flags); pcall(TS.native, f, k); n.i = n.i + 1
    elseif s[1] == "wait" then
      n.t = n.t + dt
      if n.t < s[2] then return end
      n.t, n.i = 0, n.i + 1
      dt = 0
    elseif s[1] == "msg" then
      if n.open then return end
      local ev = f.events
      local ok = ev and ev:openText(s[2], nil, function() n.open = false; n.i = n.i + 1 end)
      if ok then
        n.open = true
        M.stats.messages = M.stats.messages + 1
        if ev.box then ev.box.tvStyle = M.STYLE end
        return
      end
      M.stats.missingText = M.stats.missingText + 1
      n.i = n.i + 1
    else n.i = n.i + 1 end
  end
end

-- ---- the message's look: window 0x40 opened with style 5 (0x80106698's 4th argument) ----
-- The real game shows these lines with no frame: white text with a shadow over a faint
-- band across the lower screen (compared with Dolphin). The band's alpha / rectangle
-- are RECONSTRUCTED from the Dolphin picture (the style's own window code is not read).
M.STYLE = 5
M.BAND = { y = 262, h = 80, alpha = 0.28 }   -- 640 x 480 space
M.TEXT = { x = 54, y = 286, lh = 27 }

local function drawSubtitle(ev, L)
  local b = ev.box
  local lines = b.pages[b.page] or {}
  local g = love.graphics
  local okU, ui = pcall(function() return require("src.colosseum.field.GameUi").get(ev.f) end)
  local E = require("src.colosseum.field.FieldEvents")
  local left = math.floor(b.shown)
  if okU and ui then
    ui:begin(L)
    g.setColor(0, 0, 0, M.BAND.alpha)
    g.rectangle("fill", -2000, M.BAND.y, 4640, M.BAND.h)
    local K = require("src.colosseum.field.FieldSkin")
    local y0 = M.TEXT.y - (math.max(2, #lines) - 2) * M.TEXT.lh / 2
    for i, l in ipairs(lines) do
      local part = E.cut(l, left)
      local n = #require("src.colosseum.field.GameUi").codes(part)
      if n > 0 then ui:text(K.F_MSG, l, M.TEXT.x, y0 + (i - 1) * M.TEXT.lh, { color = { 1, 1, 1, 1 }, shadow = { 0, 0, 0, 0.7 }, max = n }) end
      left = left - #l
      if left <= 0 then break end
    end
    ui:finish()
    return
  end
  -- no menu art in the cache: the field font in the same places
  local s = math.min(L.view.w / 640, L.view.h / 480)
  local ox, oy = L.view.x + (L.view.w - 640 * s) / 2, L.view.y + (L.view.h - 480 * s) / 2
  g.setColor(0, 0, 0, M.BAND.alpha)
  g.rectangle("fill", L.view.x, oy + M.BAND.y * s, L.view.w, M.BAND.h * s)
  local fn = ev.f:font(20 * L.u)
  g.setFont(fn)
  for i, l in ipairs(lines) do
    local t = E.cut(l, left)
    local x, y = ox + M.TEXT.x * s, oy + (M.TEXT.y + (i - 1) * M.TEXT.lh) * s
    g.setColor(0, 0, 0, 0.7); g.print(t, x + 2, y + 2)
    g.setColor(1, 1, 1, 1); g.print(t, x, y)
    left = left - #l
    if left <= 0 then break end
  end
  g.setColor(1, 1, 1, 1)
end

-- ---- a TV's press-A plane: the common script's function 19 (links { k = "common", fn = 19, m = 3 }) ----
-- The port does not run the common script. Its function 19 places a camera per floor id,
-- plays the news jingle (song row 28, or 1133 after flag 2778 / 2779), calls native 182 and
-- puts things back. Here only native 182's part runs (the bulletin, the channel, the
-- message); the camera move and the jingle are NOT ported (their values live in the common
-- script, which the cache does not keep).
M.COMMON_TV = 19

-- the TV link of a press-A plane next to Wes (nil when none)
function M.tvLinkNear(ev)
  local f = ev.f
  local p = f and f.player
  if not (p and f.coll and ev.links) then return nil end
  local ids = {}
  local okP, near = pcall(require("src.colosseum.field.FieldPress").near, f.coll, p.x, p.y, p.z, p.radius + 8, p.height)
  if okP then for _, id in ipairs(near or {}) do ids[id] = true end end
  local okT, trig = pcall(f.coll.triggers, f.coll, p.x, p.y, p.z, p.radius + 6, p.height)
  if okT then for _, t in ipairs(trig or {}) do ids[t.id] = true end end
  for _, k in ipairs(ev:links(f.rec) or {}) do
    if k.k == "common" and k.fn == M.COMMON_TV and k.m == 3 and ids[k.t] then return k end
  end
  return nil
end

function M.installEvents()
  local E = require("src.colosseum.field.FieldEvents")
  if E._tvNews then return end
  E._tvNews = true
  local oPress = E.pressA
  function E:pressA(...)
    local f = self.f
    if f and f._tvNews and not self.box then return true end -- a bulletin is on (its message box still takes A)
    local r = oPress(self, ...)
    if r then return r end
    local ok, k = pcall(M.tvLinkNear, self)
    if ok and k and not self.box then
      M.stats.presses = (M.stats.presses or 0) + 1
      M.start(f, nil, nil)
      return true
    end
    return r
  end
  local oBox = E.drawBox
  function E:drawBox(L, ...)
    if self.box and self.box.tvStyle == M.STYLE then
      local ok, e = pcall(drawSubtitle, self, L)
      if ok then return end
      M.stats.lastError = tostring(e)
    end
    return oBox(self, L, ...)
  end
end

-- the VM handler (installed by TvScreen.install)
function M.handler(vm, th, a)
  local f = require("src.colosseum.video.TvScreen").currentField
  if not (f and th) then return 1 end
  M.start(f, vm, th)
  return require("src.colosseum.ScriptVM").block(th, "tvnews")
end

return M
