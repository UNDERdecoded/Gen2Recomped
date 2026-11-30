-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 103: the health and follower a saved / continued file gets.
--
-- The cartridge writes a file only through Death_Func15 (GBA 0x080B128C;
-- zelda3 0x09F50F): the game over's continue / save choices and SAVE AND
-- QUIT (module 0x17's states 0x080B16D8 / 0x080B1958 call it). Before the
-- save it
--   * drops the followers 6, 13, 10 and 9 (`cmp r0, #6 / #0xd / #0xa / #9`
--     at 0x080B132E.., `movs r1, #0` 0x080B1344 -> +0x1663): the super bomb
--     (13) and the others do not survive a save or a death;
--   * sets the current health to kHealthAfterDeath[capacity >> 3] << 3
--     (`ldr r1, =0x0816E90F` 0x080B134A, `lsrs #3` 0x080B1350, `lsls #3`
--     0x080B1356 -> 0x0200234D): the GBA table counts hearts (21 entries;
--     zelda3's table holds the same values times 8). It is written whatever
--     the health was: a file always continues with that many hearts.
-- The port's continue after a death set min(max, 0x18) (round 7's SNES
-- note) and its saves kept the current health and follower. Now:
--   * G:save() (the host's SAVE GAME, the cartridge's only way to keep a
--     file) returns copies of stats / progress with the health and follower
--     of Death_Func15; the running game keeps its own values;
--   * the game over's continue gives the table's health.
-- OURS: the host's SAVE GAME does not quit (the cartridge's save always
-- ends the play; the file is what the cartridge would have written).

local bit = require("bit")
local band, rshift = bit.band, bit.rshift

local M = { NAME = "save103" }

M.LIT = { at = 0x080B134A, value = 0x0816E90F, n = 21 }
M.IMMS = {
  f1 = { 0x080B132E, 0x2806 }, f2 = { 0x080B1332, 0x280D }, f3 = { 0x080B1336, 0x280A }, f4 = { 0x080B133A, 0x2809 },
  zero = { 0x080B1344, 0x2100 }, shr = { 0x080B1350, 0x08C0 }, shl = { 0x080B1356, 0x00C0 },
  room0 = { 0x080B131A, 0x2900 },   -- `cmp r1, #0` on the room (+0x9DA): room 0 -> player_is_indoors (+0x9B2) = 0
}

local function off(a) return a - 0x08000000 end

-- the word a Thumb `ldr rX, [pc, #imm]` at a loads
local function litOf(rom, a)
  local h = rom:u16(off(a))
  if band(h, 0xF800) ~= 0x4800 then return nil end
  local la = band(a + 4, 0xFFFFFFFC) + band(h, 0xFF) * 4
  return rom:u16(off(la)) + rom:u16(off(la) + 2) * 65536
end
M.litOf = litOf

function M.extract(rom, R, check)
  if not rom then return {} end
  local ok = litOf(rom, M.LIT.at) == M.LIT.value
  local fol = {}
  for k, e in pairs(M.IMMS) do
    local h = rom:u16(off(e[1]))
    if h ~= e[2] then ok = false end
    if k:match("^f%d$") then fol[#fol + 1] = band(h, 0xFF) end
  end
  local hearts = ok and rom:bytesU8(off(M.LIT.value), M.LIT.n) or {}
  for _, v in ipairs(hearts) do if v < 1 or v > 20 then ok = false end end
  if check then check(ok, "save103: Death_Func15's follower compares and health table (literal, immediates)") end
  if not ok then return {} end
  table.sort(fol)
  return { hearts = hearts, followers = fol }
end

local function T(game) local t = game and game.data and game.data.t and game.data.t.save103 return t and t.hearts and t.hearts[1] and t or nil end
M.tabs = T

-- kHealthAfterDeath[capacity >> 3] << 3 (nil without the import)
function M.health(game)
  local t = T(game)
  if not t then return nil end
  local cap = game.stats and game.stats.healthMax or 24
  local i = rshift(math.max(0, math.min(255, cap)), 3)
  local h = t.hearts[math.min(#t.hearts, i + 1)]
  return h and math.min(cap, h * 8) or nil
end

function M.dropsFollower(game, f)
  local t = T(game)
  for _, v in ipairs(t and t.followers or {}) do if v == f then return true end end
  return false
end

local function copy(t) local o = {} for k, v in pairs(t or {}) do o[k] = v end return o end

-- Death_Func15's continue spot in the Dark World (0x080B131A: room 0 -> player_is_indoors 0; outdoors, or
-- indoors with no palace, -> dungeon_room_index 0x20): true when the continue goes to the pyramid
function M.toPyramid(game)
  if not (game.link and game.link.world == "dw" and game.data and game.ow) then return false end
  if not require("src.zelda.alttp.Continue101").spot(game.data) then return false end
  local inside = game.interior
  if not inside then return true end
  if inside.room == 0 then return true end
  local palace = inside.entrance and inside.entrance.palace or 0xFF
  return palace == 0xFF
end

function M.applySave(game, s)
  if M.disabled or type(s) ~= "table" or type(s.alttp) ~= "table" then return s end
  local h = M.health(game)
  if not h then return s end
  local a = s.alttp
  a.stats = copy(a.stats)
  a.stats.health = h
  a.progress = copy(a.progress)
  if M.dropsFollower(game, a.progress.follower or 0) then a.progress.follower = 0 end
  a.save103 = true
  M.saves = (M.saves or 0) + 1
  return s
end

function M.install(G)
  if G.save103Installed then return end
  G.save103Installed = true
  local save0 = G.save
  function G:save(...)
    return M.applySave(self, save0(self, ...))
  end
  local go0 = G.updateGameOver
  if go0 then
    function G:updateGameOver(...)
      local go = self.gameOver
      if go and not M.disabled and (go.t or 0) + 1 >= (G.GAMEOVER_FRAMES or 96) and M.toPyramid(self) then
        -- Death_Func15's Dark World continue: Link outdoors (room 0 counts as outdoors), or indoors outside a
        -- palace -> dungeon_room_index 0x20 -> the overworld through room 0x20's exit (the pyramid)
        local ex = require("src.zelda.alttp.Continue101").spot(self.data)
        self.gameOver = nil
        self.blink, self.recoil, self.swing = 0, nil, nil
        if self.dropCarry then self:dropCarry() end
        local lk = self.link
        lk.world, lk.x, lk.y, lk.facing = "dw", ex.x, ex.y, 2
        if self.actors then self.actors.room = nil end
        self.state = "play"
        self.interior, self.roomImages, self.roomScroll = nil, nil, nil
        self.owActors, self.oweState, self.drops = nil, nil, nil
        if self.syncKeys then self:syncKeys() end
        self.area = self.ow:area(self:screen())
        self.cam = self:cameraFor(self.area)
        self.exitWalk = nil
        self.continues = (self.continues or 0) + 1
        local h = M.health(self)
        if h then self.stats.health = h end
        local f = self.progress and self.progress.follower or 0
        if M.dropsFollower(self, f) then self.progress.follower = 0 end
        M.continues, M.pyramid = (M.continues or 0) + 1, (M.pyramid or 0) + 1
        return
      end
      local r = go0(self, ...)
      if not self.gameOver and not M.disabled then
        local h = M.health(self)
        if h then self.stats.health = h end
        local f = self.progress and self.progress.follower or 0
        if M.dropsFollower(self, f) then self.progress.follower = 0 end
        M.continues = (M.continues or 0) + 1
      end
      return r
    end
  end
end

return M
