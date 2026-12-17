-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE SHADOW POKEMON LAB'S DNA SAMPLES AND DNA LOCK (round 37), from start.dol:
--
--   * NATIVE 203 (box, item, qty), 0x80115E04: writes a treasure box row's
--     content (+0x0C) and quantity (+0x01). The lab's floors call it at every
--     floor load: the three boxes of the set the lab's gate scene picked
--     (flags 2851 / 2852 / 1111 / 1112) get the three DNA SAMPLES held in the
--     values 1113 / 1114 / 2721 (one each). Without it the boxes gave nothing.
--   * NATIVE 205 (item), 0x801C8834: a DNA SAMPLE's POKeMON (0 for any other
--     item); B1's DNA analyzer prints it ("This DNA SAMPLE was that of ...").
--   * NATIVE 204 (a, b, c), 0x801C8688 -> 0x800884BC: the three samples'
--     POKeMON are stored, each must be in the 3 x 3 grid (else 0 at once);
--     then the LOCK SCENE (0x387: native 206, 0x80087C64) runs and 204
--     returns 1 when it ended with the three right POKeMON, 0 when cancelled.
--   * THE LOCK SCREEN (0x80087C64): a cursor on the 3 x 3 grid starting in
--     the middle (column 1, row 1); the D-pad moves it (bits 1 / 2 rows -1 /
--     +1, bits 4 / 8 columns -1 / +1, kept inside), waiting for the cursor's
--     move before taking input again; A marks the cell (sound 0x3C6 when it
--     is already marked) and lights the next of three lamps; on the third
--     mark the three marked POKeMON are compared with the stored three (in
--     any order): all three -> sound 0x4A1, wait, done (0); else sound 0x26,
--     wait, every mark and lamp cleared. B takes the last mark back (sound
--     0x3C7); B with no mark leaves (1).
--   * NATIVE 207: 0x80075638 / 0x8007565C (an item-use state) - no-op here.
-- RECONSTRUCTED: the lock's picture (the game draws a 3D panel: models
-- 0x107E1009 cursor / 0x107E100B lamps / the nine cells, and an event camera
-- 0x62D); here a 2D panel with the POKeMON names; the cursor-move wait
-- (8 frames); which D-pad bit is up / down / left / right.

local M = {}
M.N = { BOX_CONTENT = 203, LOCK = 204, SPECIES = 205, ITEM_STATE = 207 }
M.SOUND = { FAIL = 0x26, PICKED = 0x3C6, UNDO = 0x3C7, OPEN = 0x4A1 }
M.MOVE_WAIT = 8
M.stats = { contents = 0, species = 0, locks = 0, solved = 0, cancelled = 0, fails = 0, item207 = 0 }

local function num(v) return type(v) == "number" and v or 0 end

local docs = setmetatable({}, { __mode = "k" })
function M.load(cache)
  if not cache then return nil end
  if docs[cache] == nil then
    local ok, v = pcall(cache.loadLua, cache, require("src.colosseum.Lab37Import").PATH)
    docs[cache] = ok and type(v) == "table" and v or false
  end
  return docs[cache] or nil
end

function M.species(doc, item) return doc and doc.items and doc.items[item] or 0 end

-- ---- the lock (pure state; the screen below draws it) ----------------------------------
function M.newLock(grid, want)
  return { grid = grid, want = want, col = 1, row = 1, marked = {}, picks = {}, wait = 0, result = nil, sounds = {} }
end

local function cell(L, c, r) return r * 3 + c + 1 end

-- one press: "up" / "down" / "left" / "right" / "a" / "b". Returns true when it acted.
function M.press(L, b)
  if L.result ~= nil or L.wait > 0 then return false end
  if b == "a" then
    local k = cell(L, L.col, L.row)
    if L.marked[k] then L.sounds[#L.sounds + 1] = M.SOUND.PICKED; return true end
    L.marked[k] = true
    L.picks[#L.picks + 1] = k
    if #L.picks >= 3 then
      local match = 0
      for _, pk in ipairs(L.picks) do
        local s = L.grid[pk]
        for _, w in ipairs(L.want) do if s == w then match = match + 1; break end end
      end
      if match >= 3 then
        L.sounds[#L.sounds + 1] = M.SOUND.OPEN
        L.waitSound, L.after = M.SOUND.OPEN, 0
      else
        L.sounds[#L.sounds + 1] = M.SOUND.FAIL
        L.waitSound, L.after = M.SOUND.FAIL, "reset"
        M.stats.fails = M.stats.fails + 1
      end
      L.wait = 2
    end
    return true
  elseif b == "b" then
    if #L.picks == 0 then L.result = 1; return true end
    L.sounds[#L.sounds + 1] = M.SOUND.UNDO
    local k = table.remove(L.picks)
    L.marked[k] = nil
    return true
  end
  local c, r = L.col, L.row
  if b == "up" and r > 0 then r = r - 1
  elseif b == "down" and r < 2 then r = r + 1
  elseif b == "left" and c > 0 then c = c - 1
  elseif b == "right" and c < 2 then c = c + 1
  else return false end
  L.col, L.row = c, r
  L.wait = M.MOVE_WAIT
  return true
end

-- a frame: waits (the cursor's move, the result sound)
function M.tick(L, playing)
  if L.wait > 0 then
    L.wait = L.wait - 1
    if L.wait <= 0 and L.waitSound then
      if playing and playing(L.waitSound) then L.wait = 1; return end
      local after = L.after
      L.waitSound, L.after = nil, nil
      if after == "reset" then L.marked, L.picks = {}, {}
      elseif after ~= nil then L.result = after end
    end
  end
end

-- ---- the screen ------------------------------------------------------------------------
local KEYS = { up = "up", down = "down", left = "left", right = "right", w = "up", s = "down", a = "left", d = "right",
  ["return"] = "a", space = "a", z = "a", kpenter = "a", escape = "b", backspace = "b", x = "b" }
local PADS = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "a", b = "b" }

local function play(f, id) pcall(require("src.colosseum.ColosseumAudio").play, id, f and f.cache) end
local function playing(id)
  local ok, v = pcall(require("src.colosseum.ColosseumAudio").isPlaying, id)
  return ok and v
end

local function flush(f, L)
  for _, id in ipairs(L.sounds) do play(f, id) end
  L.sounds = {}
end

function M.name(f, species)
  local shop = f and f.scripts and f.scripts.shop
  local S8 = require("src.colosseum.field.FieldScene8")
  local c = shop and shop.common and shop:common()
  local n = c and c[S8.SPECIES_TEXT + species]
  if type(n) == "string" and #n > 0 then return (n:gsub("[%z\1-\31]", "")) end
  return "#" .. tostring(species)
end

local function finish(ev)
  local L = ev.lock37
  ev.lock37 = nil
  if L and L.cb then L.cb(L.result == 0 and 1 or 0) end
end

function M.patchEvents(E)
  if not E or E._lock37 then return end
  E._lock37 = true
  local oBusy, oKey, oPad, oDraw, oAfter = E.busy, E.keypressed, E.gamepadpressed, E.draw, E.afterMove
  function E:busy() return self.lock37 ~= nil or oBusy(self) end
  function E:blocksMove() return self:busy() end
  function E:keypressed(key)
    local L = self.lock37
    if L then
      if KEYS[key] then M.press(L, KEYS[key]); flush(self.f, L) end
      return true
    end
    return oKey(self, key)
  end
  function E:gamepadpressed(b)
    local L = self.lock37
    if L then
      if PADS[b] then M.press(L, PADS[b]); flush(self.f, L) end
      return true
    end
    return oPad(self, b)
  end
  function E:afterMove(dt)
    local L = self.lock37
    if L then
      M.tick(L, playing)
      if L.result ~= nil then
        if L.result == 0 then M.stats.solved = M.stats.solved + 1 else M.stats.cancelled = M.stats.cancelled + 1 end
        finish(self)
      end
    end
    return oAfter(self, dt)
  end
  function E:draw(Lo)
    oDraw(self, Lo)
    if self.lock37 then M.draw(self, Lo) end
  end
end

function M.draw(ev, Lo)
  local g = love.graphics
  local L, f = ev.lock37, ev.f
  local v = Lo.view
  g.setColor(0, 0, 0, 0.55)
  g.rectangle("fill", v.x, v.y, v.w, v.h)
  local cw = math.min(v.w * 0.26, 210 * Lo.u)
  local chh = cw * 0.42
  local gx, gy = v.x + (v.w - cw * 3) / 2, v.y + v.h * 0.2
  local fn = f:font(15 * Lo.u)
  g.setFont(fn)
  for r = 0, 2 do
    for c = 0, 2 do
      local k = cell(L, c, r)
      local x, y = gx + c * cw, gy + r * chh
      if L.marked[k] then g.setColor(0.25, 0.75, 0.45, 0.95) else g.setColor(0.12, 0.16, 0.24, 0.95) end
      g.rectangle("fill", x + 3, y + 3, cw - 6, chh - 6, 6, 6)
      g.setColor(1, 1, 1, 1)
      g.printf(M.name(f, L.grid[k] or 0), x + 6, y + chh / 2 - fn:getHeight() / 2, cw - 12, "center")
      if c == L.col and r == L.row then
        g.setColor(1, 0.85, 0.2, 1)
        g.setLineWidth(3 * Lo.u)
        g.rectangle("line", x + 2, y + 2, cw - 4, chh - 4, 6, 6)
        g.setLineWidth(1)
      end
    end
  end
  -- the three lamps
  for i = 1, 3 do
    local on = i <= #L.picks
    g.setColor(on and 1 or 0.3, on and 0.3 or 0.3, on and 0.25 or 0.3, 1)
    g.circle("fill", v.x + v.w / 2 + (i - 2) * 30 * Lo.u, gy + chh * 3 + 24 * Lo.u, 9 * Lo.u)
  end
  g.setColor(1, 1, 1, 1)
end

-- ---- natives -------------------------------------------------------------------------
function M.install(scripts, t)
  local VM = require("src.colosseum.ScriptVM")
  local H = require("src.colosseum.ScriptNatives").HANDLED
  local function h(n, fn) t[n] = fn; H[n] = true end
  local f = scripts.f
  pcall(M.patchEvents, require("src.colosseum.field.FieldEvents"))
  h(M.N.BOX_CONTENT, function(_, _, a)
    local box, item, qty = num(a[2]), num(a[3]), num(a[4])
    local doc = require("src.colosseum.field.Box25").load(f and f.cache)
    local row = doc and doc.boxes and doc.boxes[box]
    if not row then return -1 end
    row.item, row.qty = item, qty
    M.stats.contents = M.stats.contents + 1
    return 0
  end)
  h(M.N.SPECIES, function(_, _, a)
    M.stats.species = M.stats.species + 1
    return M.species(M.load(f and f.cache), num(a[2]))
  end)
  h(M.N.ITEM_STATE, function() M.stats.item207 = M.stats.item207 + 1; return 0 end)
  h(M.N.LOCK, function(vm, th, a)
    local doc = M.load(f and f.cache)
    local ev = f and f.events
    if not (doc and doc.grid and ev) then return 0 end
    local want = { M.species(doc, num(a[2])), M.species(doc, num(a[3])), M.species(doc, num(a[4])) }
    -- 0x800884BC: each stored POKeMON must be in the grid, else 2 (-> 204 returns 0)
    for _, w in ipairs(want) do
      local found = false
      for _, s in ipairs(doc.grid) do if s == w then found = true end end
      if not found then return 0 end
    end
    M.stats.locks = M.stats.locks + 1
    local L = M.newLock(doc.grid, want)
    L.cb = function(r) if vm == scripts.vm then vm:resume(th, r) end end
    ev.lock37 = L
    return VM.block(th, "lock37")
  end)
end

return M
