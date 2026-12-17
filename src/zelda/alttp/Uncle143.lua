-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 143: THE UNCLE AT HOME, STANDING THROUGH THE OPENING AND WALKING OUT.
--
-- Traced on the GBA: sprite 0x73's main routine (the entry of the sprite
-- table, 0x080F3794) draws (0x080F327C), returns if inactive, then picks by
-- its subtype the routine table at the literal of 0x080F37AC; subtype 0 (at
-- home) 0x080F37D8 moves the sprite (`bl` 0x080C3568) and runs its state from
-- the table at the literal of 0x080F37E6: 0 the telepathy, 1 the brightening
-- (Dark141), 2 the uncle's message (Bed142 / the opening's text, next state, the
-- walking frame `movs r0, #1` 0x080F3890), 3 0x080F3138 the walk: with the
-- timer +0xFC2 at 0, on the first leg y - `subs r0, #2` (0x080F3162), then
-- the leg's timer / direction from the tables at the literals of 0x080F3166 /
-- 0x080F3176, the x / y speeds by direction from the literals of 0x080F3186 /
-- 0x080F3196, the leg + 1 and past `cmp r0, #3` (0x080F31AA) the next state;
-- the walking frame (frame >> `lsrs #3` 0x080F31C6) & 1; 4 0x080F38AC: the
-- progress flag +0x165F | `movs r1, #0x10` (0x080F38CC) and the sprite gone.
-- Found: the port never spawned the house's sprites during the opening (its
-- room frame, which spawns them, waits for the texts / the bed), and dropped
-- the uncle once the opening ended: the house was empty from the start.
-- Now: the house's list is spawned when the opening starts (the uncle kept
-- while it runs, as before), the uncle stands where the list puts him and,
-- once his text is over, walks the cartridge's legs (speeds in 1/16 px, the
-- leg timers) with his walking frames and leaves the room at the leg count.
-- OURS: the walk is run from the game's frame (not the sprite slot's); the
-- port keeps no +0x165F (Start143 / the rest read the port's own state).

local bit = require("bit")
local band = bit.band

local M = { NAME = "uncle143" }

M.SITES = {
  main = 0x080F3794, subLit = 0x080F37AC, home = 0x080F37D9, moveCall = 0x080F37E2, move = 0x080C3568,
  stateLit = 0x080F37E6, walk = 0x080F3139, gone = 0x080F38AD, textState = 0x080F3861,
  nudge = 0x080F3162, timerLit = 0x080F3166, dirLit = 0x080F3176, xvLit = 0x080F3186, yvLit = 0x080F3196,
  legs = 0x080F31AA, animShift = 0x080F31C6, flag = 0x080F38CC, walkFrame = 0x080F3890,
}
M.HOUSE = 0x104

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
local function off(a) return a - 0x08000000 end
local function s8(v) return v >= 128 and v - 256 or v end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  local ok = blTarget(rom, S.moveCall) == S.move
  local sub = lit(rom, S.subLit)
  local st = lit(rom, S.stateLit)
  ok = ok and sub and st and rom:u32(off(sub)) == S.home
  ok = ok and rom:u32(off(st) + 2 * 4) == S.textState and rom:u32(off(st) + 3 * 4) == S.walk and rom:u32(off(st) + 4 * 4) == S.gone
  local nh = rom:u16(off(S.nudge))   -- subs r0, #n
  t.nudge = (band(nh, 0xFF00) == 0x3800) and band(nh, 0xFF) or nil
  t.legs = imm8(rom, S.legs, 0xFF00, 0x2800)
  local sh = rom:u16(off(S.animShift))   -- lsrs r0, r0, #n
  t.animShift = (band(sh, 0xF83F) == 0x0800) and band(bit.rshift(sh, 6), 0x1F) or nil
  t.flag = imm8(rom, S.flag, 0xFF00, 0x2100)
  local tl, dl, xl, yl = lit(rom, S.timerLit), lit(rom, S.dirLit), lit(rom, S.xvLit), lit(rom, S.yvLit)
  ok = ok and t.nudge and t.legs and t.animShift and t.flag and tl and dl and xl and yl and true or false
  if ok then
    t.timer, t.dir, t.xv, t.yv = {}, {}, {}, {}
    for i = 0, t.legs - 1 do t.timer[i + 1] = rom:u8(off(tl) + i); t.dir[i + 1] = rom:u8(off(dl) + i) end
    for d = 0, 3 do t.xv[d + 1] = s8(rom:u8(off(xl) + d)); t.yv[d + 1] = s8(rom:u8(off(yl) + d)) end
    for i = 1, t.legs do if t.dir[i] > 3 then ok = false end end
    ok = ok and t.timer[1] > 0 and t.timer[2] > 0
  end
  if check then check(ok == true, "uncle143: the uncle's walk out (sub / state tables, leg / speed tables via literals, immediates, the move call checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

local function uncle(game)
  local acts = game.actors
  if not (acts and acts.list and acts.room == M.HOUSE) then return nil end
  for i, a in ipairs(acts.list) do
    if a.type == 0x73 and a.home143 and not a.dead then return a, i end
  end
  return nil
end
M.uncle = uncle

-- one frame of state 3 / 4 on the actor a (a.w143 = { leg, timer, xv, yv, sx, sy, done }): the timer counts first
-- (Sprite_TimersAndOam), the move (0x080C3568) before the state, then a new leg at timer 0; "gone" in state 4
function M.step(t, a, frame)
  local w = a.w143
  if not w then
    w = { leg = 0, timer = 0, xv = 0, yv = 0, sx = a.x * 16, sy = a.y * 16 }
    a.w143 = w
  end
  if w.done then return "gone" end
  if w.timer > 0 then w.timer = w.timer - 1 end
  w.sx, w.sy = w.sx + w.xv, w.sy + w.yv
  if w.timer == 0 then
    if w.leg == 0 then w.sy = w.sy - t.nudge * 16 end
    local i = w.leg + 1
    local d = t.dir[i]
    -- the draw (Uncle_Draw) indexes its table by this byte itself: the port's drawUncle maps a.dir through
    -- Sprites.SNES_DIR (x -> 3 - x), so the byte is put back that way
    w.timer, a.dir, a.gbaDir143 = t.timer[i], 3 - d, d
    w.xv, w.yv = t.xv[d + 1], t.yv[d + 1]
    w.leg = i
    if w.leg >= t.legs then w.done = true end
  end
  a.x, a.y = math.floor(w.sx / 16), math.floor(w.sy / 16)
  a.moving = true
  a.walkFrame143 = band(bit.rshift(frame or 0, t.animShift), 1)
  return nil
end

function M.install(G)
  if G.uncle143Installed then return end
  G.uncle143Installed = true
  local up0 = G.update
  function G:update(...)
    local t = not M.disabled and T(self)
    local inside = self.interior
    local home = t and self.state == "room" and inside and inside.room == M.HOUSE
    -- the opening: the house's list (the uncle kept while the opening runs)
    if home and self.opening and self.actors and self.actors.room ~= M.HOUSE then
      self.actors:enterRoom(inside)
      -- only the uncle: the house's other entry, the GBA's 0xF3, kills itself in its prep (Sprites31; its carvings
      -- need a riddle count a new file does not have) -- unprepped, the port would draw it as a stray shadow
      local keep = {}
      for _, a in ipairs(self.actors.list or {}) do
        if a.type == 0x73 then a.home143 = true; keep[#keep + 1] = a; self.uncle143Spawns = (self.uncle143Spawns or 0) + 1 end
      end
      self.actors.list = keep
    end
    local r = up0(self, ...)
    if home and not self.opening and not self.textBox and not self.menu and not self.start143 and not self.gameOver then
      local a, i = uncle(self)
      if a then
        if M.step(t, a, self.frame) == "gone" then
          table.remove(self.actors.list, i)
          self.uncle143Gone = (self.uncle143Gone or 0) + 1
        end
      end
    end
    return r
  end
end

return M
