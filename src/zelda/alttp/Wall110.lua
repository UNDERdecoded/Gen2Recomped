-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 110: THE HELD SWORD TAPS THE WALL (spark, sound, the tile under the tip).
--
-- Traced with the r110 kit (py109/td.py, lituse.py):
--
--   * bitmask_of_dragstate (+0x16FA). HandlePushingBonkingSnaps_Y / _X
--     (0x080957E8.. / 0x08096D..): when the pass was blocked squarely (both
--     corners, the middle, or on the 8 px grid: 0x08095A0C / 0x08095A14) and
--     Link faces the way he moved (+0x1726 * 2 == facing, 0x08095A26), then
--     at once while the sword is out (button_b_frames +0x16EA != 0,
--     0x08095A46), else when the push timer (+0x1803) runs out, the
--     dragstate gets the pass's axis bit (+0x179F, 1 on the cardinal passes)
--     -- shifted << 3 (`lsls #0x1b; lsrs #0x18`, 0x08095A6A) when tiledetect
--     +0x1784 & 0x20 (`movs r0, #0x20`), i.e. when the MIDDLE probe met a
--     tile whose handler ORs its probe bit << 4 into +0x1784 (0x080A0974: the
--     attributes the handler tables 0x0816832C / 0x0816872C give it, walked at
--     import -- the door / lock tiles 0xF0-0xFF). The timer is 32 again after
--     (`movs r0, #0x20`, 0x08095AB4). A free pass (no probe blocked) on floor
--     0 (+0xA10) clears bits 9 (`movs r0, #0xf6`, 0x08095AAA); no direction
--     held clears the whole byte (0x08098252).
--   * Player_Sword_SpinAttackJerks_HoldDown (0x0809D0EC): with B held, when
--     dragstate & 0x80 is clear and dragstate & 9 is set (0x0809D14E), the
--     jerk frames 10..12 run even with set_when_damaging_enemies 0 (no
--     charge); each time they wrap (step 13, `cmp r2, #0xd` 0x0809D1A6), if
--     Link has a sword ((+0x0200233D + 1) & 0xFE) and dragstate & 9:
--       AncillaAdd(0x1B) (0x080ABC3C via 0x0809D1CA): ancilla_item_to_link
--         (+0xE29) = 5, timer (+0x1844) = 1, x / y = Link + the s8 tables
--         (`ldr =0x0816E0B0` / `=0x0816E0AC`)[facing / 2], floor = Link's;
--       the sound 0x71, or 9 when dragstate & 8 (0x0809D1D8 / 0x0809D1F4 --
--         Sfx.lua's "tink" / "clink" sites);
--       TileDetect_MainHandler(1) (0x0809EEB4): the tile at the sword's tip
--         (OwSword.cut outdoors: bushes / grass are cut).
--     Without the wall (and set_when_damaging_enemies 0) the charge path
--     (0x0809D228) puts button_b_frames back to 9.
--   * Ancilla 0x1B (the handler table 0x081717C4, entry 0x1A = 0x0811C105):
--     the timer - 1 each frame; when it turns negative the stage (+0xE29) + 1
--     -- at 8 (`cmp r0, #8`) the ancilla ends -- and the timer is 1 again;
--     drawn every frame it lives (0x0811C17C): four entries of stage * 4 in
--     the char / flags / y / x tables (`ldr =0x0817F842` / `=0x0817F862` /
--     `=0x0817F882` / `=0x0817F8A2`), char 0 = none, flags & 0xCF | the OAM
--     priority of the ancilla's floor (`ldr =0x081718D4`), 8 x 8.
--
-- Every number is read at import ({} -> no tap, as before).
-- OURS: the spark is drawn over the room's sprites under the HUD (as
-- Spark108); one wall spark at a time (a new tap restarts it); the indoor
-- TileDetect_MainHandler(1) is not run (no indoor tile acts on the sword
-- tip in the port); the +0x1784 bit is taken from the pass's middle probe
-- (the cartridge re-runs the detection after the snap); +0x1626 = 3 (set by
-- the ancilla each frame) is not kept.

local bit = require("bit")
local band, bor, lshift = bit.band, bit.bor, bit.lshift

local M = { NAME = "wall110" }

M.CODE = {
  -- Player_Sword_SpinAttackJerks_HoldDown
  dragLit = { 0x0809D140, 0x16FA }, mask9 = 0x0809D14E,      -- movs r0, #9
  wrap = 0x0809D1A6,                                          -- cmp r2, #0xd
  swordLit = { 0x0809D1AA, 0x0200233D },
  dragLit2 = { 0x0809D1B8, 0x16FA }, mask9b = 0x0809D1BE,
  addSlots = 0x0809D1C6, addType = 0x0809D1C8,                -- movs r0, #1; movs r1, #0x1b
  addCall = { 0x0809D1CA, 0x080ABC3C },
  hollowBit = 0x0809D1D0,                                     -- movs r0, #8
  sfxTink = 0x0809D1D8, sfxHollow = 0x0809D1F4,               -- movs r0, #0x71 / #9
  detCall = { 0x0809D1FC, 0x0809EEB4 }, detArg = 0x0809D1FA,  -- movs r0, #1; bl TileDetect_MainHandler
  -- AncillaAdd(0x1B)
  stageStart = 0x080ABC60, timerStart = 0x080ABC6E,           -- movs r1, #5 / #1
  offY = 0x080ABC84, offX = 0x080ABCB0,                       -- ldr =kWallTap_Y / _X
  -- the ancilla
  ancTable = 0x081717C4, ancFn = 0x0811C104,
  stageEnd = 0x0811C14E,                                      -- cmp r0, #8
  charLit = 0x0811C1C6, flagLit = 0x0811C20A, yLit = 0x0811C1D4, xLit = 0x0811C1EA,
  prioLit = 0x080BF17C,                                       -- Ancilla_SetOam_XY: ldr r5, =floor priority
  -- HandlePushingBonkingSnaps_Y
  pushLit = { 0x08095A2A, 0x16FA }, axisLit = { 0x08095A2E, 0x179F },
  bfLit = { 0x08095A40, 0x16EA }, timerLit = { 0x08095A4A, 0x1803 },
  detLit = { 0x08095A5C, 0x1784 }, detBit = 0x08095A62,       -- movs r0, #0x20
  shift = 0x08095A6A,                                         -- lsls r0, r2, #0x1b (<< 3 once >> 0x18)
  clear9 = 0x08095AAA, timer32 = 0x08095AB4,                  -- movs r0, #0xf6 / #0x20
  -- the tile handlers
  inTab = 0x0816832C, owTab = 0x0816872C,
  shiftFn = 0x080A0974, shiftLit = { 0x080A0986, 0x1784 }, shiftOp = 0x080A098A,   -- lsls r1, r1, #4
}

local function off(a) return a - 0x08000000 end
local function ldrLit(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  return rom:u32(off(band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4))
end
local function imm(rom, a, hi)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= hi then return nil end
  return band(h, 0xFF)
end
local function cmpImm(rom, a) return imm(rom, a, 0x2800) end
local function movImm(rom, a) return imm(rom, a, 0x2000) end
local function s8(v) return v >= 0x80 and v - 0x100 or v end
local blTarget = function(rom, a)
  local h1, h2 = rom:u16(off(a)), rom:u16(off(a) + 2)
  if band(h1, 0xF800) ~= 0xF000 or band(h2, 0xF800) ~= 0xF800 then return nil end
  local o = band(h1, 0x7FF) * 4096 + band(h2, 0x7FF) * 2
  if o >= 0x400000 then o = o - 0x800000 end
  return a + 4 + o
end

function M.extract(rom, R, check)
  if not rom then return {} end
  local C = M.CODE
  local t = {}
  local ok = ldrLit(rom, C.dragLit[1]) == C.dragLit[2] and ldrLit(rom, C.dragLit2[1]) == C.dragLit2[2]
             and ldrLit(rom, C.swordLit[1]) == C.swordLit[2]
             and blTarget(rom, C.addCall[1]) == C.addCall[2] and blTarget(rom, C.detCall[1]) == C.detCall[2]
             and ldrLit(rom, C.pushLit[1]) == C.pushLit[2] and ldrLit(rom, C.axisLit[1]) == C.axisLit[2]
             and ldrLit(rom, C.bfLit[1]) == C.bfLit[2] and ldrLit(rom, C.timerLit[1]) == C.timerLit[2]
             and ldrLit(rom, C.detLit[1]) == C.detLit[2] and ldrLit(rom, C.shiftLit[1]) == C.shiftLit[2]
             and rom:u32(off(C.ancTable) + (movImm(rom, C.addType) or 0x100) * 4 - 4) == C.ancFn + 1
  t.mask = movImm(rom, C.mask9)
  t.wrap = cmpImm(rom, C.wrap)
  t.hollow = movImm(rom, C.hollowBit)
  t.tink, t.hollowSfx = movImm(rom, C.sfxTink), movImm(rom, C.sfxHollow)
  t.detArg = movImm(rom, C.detArg)
  t.stage0, t.timer0 = movImm(rom, C.stageStart), movImm(rom, C.timerStart)   -- movs r1, #imm
  t.stageEnd = cmpImm(rom, C.stageEnd)
  t.detBit = movImm(rom, C.detBit)
  t.clear = movImm(rom, C.clear9)
  t.timer32 = movImm(rom, C.timer32)
  -- lsls r0, r2, #0x1b (then lsrs #0x18): << (0x1b - 0x18)
  local sh, sr = rom:u16(off(C.shift)), rom:u16(off(C.shift) + 2)
  if band(sh, 0xF800) == 0 and band(sr, 0xF800) == 0x0800 then
    t.shift = math.floor(band(sh, 0x07C0) / 64) - math.floor(band(sr, 0x07C0) / 64)
  end
  ok = ok and movImm(rom, C.mask9b) == t.mask and t.mask and t.wrap and t.hollow and t.tink and t.hollowSfx
       and t.detArg and t.stage0 and t.timer0 and t.stageEnd and t.detBit and t.clear and t.timer32
       and t.shift and t.shift > 0 and t.stageEnd > t.stage0 and true or false
  local oy, ox = ldrLit(rom, C.offY), ldrLit(rom, C.offX)
  local cl, fl, yl, xl = ldrLit(rom, C.charLit), ldrLit(rom, C.flagLit), ldrLit(rom, C.yLit), ldrLit(rom, C.xLit)
  local pl = ldrLit(rom, C.prioLit)
  ok = ok and oy and ox and cl and fl and yl and xl and pl and true or false
  if ok then
    t.offY, t.offX = {}, {}
    for i = 0, 3 do t.offY[i] = s8(rom:u8(off(oy) + i)); t.offX[i] = s8(rom:u8(off(ox) + i)) end
    t.chars, t.flags, t.dy, t.dx = {}, {}, {}, {}
    for i = 0, t.stageEnd * 4 - 1 do
      t.chars[i] = rom:u8(off(cl) + i); t.flags[i] = rom:u8(off(fl) + i)
      t.dy[i] = s8(rom:u8(off(yl) + i)); t.dx[i] = s8(rom:u8(off(xl) + i))
    end
    t.prio = { [0] = rom:u8(off(pl)), rom:u8(off(pl) + 1) }
    -- the attributes whose tile handler sets the +0x1784 bits << 4 (both worlds)
    local sop = rom:u16(off(C.shiftOp))
    ok = ok and band(sop, 0xF800) == 0 and math.floor(band(sop, 0x07C0) / 64) == 4
    t.hollowIn, t.hollowOw = {}, {}
    local n = 0
    for a = 0, 255 do
      if rom:u32(off(C.inTab) + a * 4) == C.shiftFn + 1 then t.hollowIn[a] = true; n = n + 1 end
      if rom:u32(off(C.owTab) + a * 4) == C.shiftFn + 1 then t.hollowOw[a] = true; n = n + 1 end
    end
    local drawn = 0
    for s = t.stage0, t.stageEnd - 1 do
      for j = 0, 3 do if t.chars[s * 4 + j] ~= 0 then drawn = drawn + 1 end end
    end
    ok = ok and n > 0 and drawn > 0
  end
  check(ok, "wall110: the held sword's wall tap (dragstate, AncillaAdd 0x1B, its draw, the hollow tiles)")
  if not ok then return {} end
  return t
end

local function T(game)
  local t = game.data and game.data.t and game.data.t[M.NAME]
  return t and t.chars and t
end
M.T = T

-- bitmask_of_dragstate after one end of HandlePushingBonkingSnaps (kind
-- "free" / "side" / "push") or a frame without a direction ("idle")
function M.push(g, lk, kind, dirMoved)
  local t = T(g)
  if not t or M.disabled then return end
  local d = g.drag110 or 0
  if kind == "idle" then g.drag110 = 0 return end
  if kind == "free" then
    if not lk.lower then d = band(d, t.clear); g.pushTimer110 = t.timer32 end
  elseif kind == "side" then
    g.pushTimer110 = t.timer32
  elseif kind == "push" then
    if (lk.facing or 0) == (dirMoved or -1) * 2 then
      local go = g.swing ~= nil
      if not go then
        local pt = (g.pushTimer110 or t.timer32) - 1
        g.pushTimer110 = pt
        if pt >= 0 then g.drag110 = d return end
      end
      local axis = 1
      local inside = g.state == "room"
      local hol = inside and t.hollowIn or t.hollowOw
      if hol[g.wallMid110 or -1] then axis = lshift(axis, t.shift) end
      d = bor(d, axis)
    end
    g.pushTimer110 = t.timer32
  end
  g.drag110 = d
end

-- the jerk loop instead of the charge (0x0809D140)
function M.poke(g)
  local t = T(g)
  if not t or M.disabled then return false end
  local d = bor(g.drag110 or 0, band(g.dragState82 or 0, 0x80))
  return band(d, 0x80) == 0 and band(d, t.mask) ~= 0
end

-- the wrap at step 13: the spark, the sound, the tile at the tip
function M.tap(g)
  local t = T(g)
  if not t or M.disabled then return false end
  -- (link_sword_type + 1) & 0xFE: a sword 1..4 (progress.sword; the level when the port keeps one)
  local p = g.progress or {}
  if not p.sword or (p.swordLevel and p.swordLevel < 1) then return false end
  local d = g.drag110 or 0
  if band(d, t.mask) == 0 then return false end
  local lk = g.link
  local f = math.floor((lk.facing or 0) / 2) % 4
  g.wallSpark110 = { stage = t.stage0, timer = t.timer0, x = lk.x + t.offX[f], y = lk.y + t.offY[f],
                     lower = lk.lower and true or false }
  g.wallTaps110 = (g.wallTaps110 or 0) + 1
  local Sfx = require("src.zelda.alttp.Sfx")
  if band(d, t.hollow) ~= 0 then pcall(Sfx.start, g, t.hollowSfx, "clink")
  else pcall(Sfx.start, g, t.tink, "tink") end
  if g.state ~= "room" and t.detArg then
    local O = require("src.zelda.alttp.OwSword")
    local p = O.tileOffset and O.tileOffset(g, t.detArg)
    if p and p[1] then pcall(O.cut, g, lk.x + p[1], lk.y + p[2]) end
  end
  return true
end

-- one frame of ancilla 0x1B: false once it ended
function M.step(t, s)
  s.timer = s.timer - 1
  if s.timer < 0 then
    s.stage = s.stage + 1
    if s.stage == t.stageEnd then return false end
    s.timer = 1
  end
  return true
end

-- the OAMs of stage `stage` at screen (x, y): { { x, y, char, flags }, ... }
function M.oams(t, stage, x, y, lower)
  local out = {}
  local pr = t.prio[lower and 1 or 0] or 0x20
  for j = 0, 3 do
    local i = stage * 4 + j
    local c = t.chars[i]
    if c and c ~= 0 then
      out[#out + 1] = { x + t.dx[i], y + t.dy[i], c, bor(band(t.flags[i], 0xCF), pr) }
    end
  end
  return out
end

local function cartCam(game)
  if game.state == "room" and game.interior then return game.roomCam end
  return game.coreCam or game.cam
end

function M.draw(game)
  local s = game.wallSpark110
  local t = T(game)
  if not (s and t) or M.disabled then return end
  local cam = cartCam(game)
  if not cam then return end
  local x, y = s.x - cam.x, s.y - cam.y
  if x < -16 or x > 256 or y < -16 or y > 240 then return end
  local spr = game.shadowSprites and game:shadowSprites()
  if not spr then return end
  for _, o in ipairs(M.oams(t, s.stage, x, y, s.lower)) do
    pcall(spr.oam, spr, o[1], o[2], o[3], o[4], 0)
  end
  game.wallSparkDraws110 = (game.wallSparkDraws110 or 0) + 1
end

function M.install(G)
  if G.wall110Installed then return end
  G.wall110Installed = true
  local D = require("src.zelda.alttp.Doors")
  D.push110 = M.push
  function G:wallPoke110() return M.poke(self) end
  function G:wallTap110() return M.tap(self) end
  local up0 = G.update
  function G:update(dt)
    local st0 = self.state
    local r = up0(self, dt)
    local s, t = self.wallSpark110, T(self)
    if s and t then
      if self.state ~= st0 or not (self.state == "play" or self.state == "room") then self.wallSpark110 = nil
      elseif not M.step(t, s) then self.wallSpark110 = nil end
    end
    return r
  end
  local hud0 = G.drawHud
  function G:drawHud(...)
    if self.wallSpark110 and not self.headless then pcall(M.draw, self) end
    return hud0(self, ...)
  end
end

return M
