-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 104: THE FOLLOWERS FACE AND WALK AS ON THE CARTRIDGE.
--
-- The user's report: Zelda (and others) following Link look the wrong way.
--
-- Root cause (Zelda, follower 1): round 10 drew the escape's Zelda with the
-- crystal maiden's picture (CrystalMaiden_Draw) through Sprites:drawZelda,
-- which maps its direction with S.SNES_DIR (0 up -> 3, 1 down -> 2, ...).
-- That map is for sprite_D (0 right, 1 left, 2 down, 3 up), but
-- CrystalMaiden_Draw's D is the follower order (kCrystalMaiden_Dma, GBA
-- 0x179630: D 0 = 0x20 / 0xC0, the up picture of kTagalongDmaAndFlags;
-- Zelda_InCell's head_dir = DirectionToFaceLink ^ 3; sprite_D =
-- tagalong_layerbits & 3 when a follower turns back into a sprite). So
-- Zelda walking up showed her right side, down her left, left her front and
-- right her back. The prison Zelda (dir 1, down) was drawn facing left.
--
-- The cartridge (GBA, traced; zelda3 names):
--   * Follower_CheckGameMode (history): while Link moves (link_x_vel |
--     link_y_vel), tagalong_var1 = (var1 + 1) % 20 and the entry is Link's
--     x, y - z and layerbits = link_direction_facing >> 1 (0 up, 1 down,
--     2 left, 3 right) | the floor bits.
--   * The movers by follower, table 0x0817E9A4: 1, 6-10, 12, 13 ->
--     Follower_BasicMover 0x08114DC4; 2 / 4 -> Follower_OldMan 0x0811510C;
--     3 / 11 -> 0x0811534C.
--   * Follower_BasicMover (0x08114FCC): while Link moves, when (var1 - 15)
--     mod 20 == var2 the follower steps on (var2 + 1 mod 20, the modulo call
--     0x081360F0): she stays 14-15 steps behind and does not close in while
--     Link stands (that is the old man's rule only: var1 - 9 every 4th frame,
--     0x081152AE).
--   * The picture (0x081155A4 -> Tagalong_Draw 0x0811571C): frame = (layer
--     bits & 3) + av: av = 4 standing (Link not moving: +0x16D6 | +0x16D7 ==
--     0, or held / immobilized; +0x1732 = 4), walking (frame counter +0x996
--     & 8) >> 1 (0x08115F14), running (+0x1804) frame counter & 4.
--     kTagalongDmaAndFlags[frame] (0x17EA0E) gives the head (char 0x20,
--     dma_var6) and body (0x22, dma_var7) pictures and their flips: right
--     (frames 3 / 7) is the left picture flipped (flags 0x44); the head /
--     body offsets kTagalongDraw_SprXY + kTagalongDraw_Offs[f] >> 3, the
--     palette kTagalongDraw_Pals[f] (follower 1: offset 0, palette 4).
--   * Follower_Initialize (entrances, spiral / straight stairs, drowning,
--     overworld loads) puts every entry on Link with his facing; a room or
--     area scroll does not: the history goes on in the world's coordinates.
--
-- Ported here:
--   * Zelda: A:updateFollower is the BasicMover history (game.zf104); the
--     escape draws her with Tagalong_Draw (M.drawZelda, Smiths' tables and
--     Zelda's follower sheet), no shadow (the cartridge draws only grass /
--     ripple pieces under a follower).
--   * Sprites:drawZelda takes the follower order (the prison Zelda), and
--     Zelda_InCell faces Link (head = DirectionToFaceLink ^ 3, the body by
--     Sprite_TrackBodyToHead: every 32nd frame, a reverse through the side).
--   * The frog / dwarf (Smiths.smTrail), Kiki (Kiki46.kkTrail) and the super
--     bomb (Games31.sbTrail) kept the old man's rule (20 behind walking, 9
--     closing in every 4th frame standing, the walk picture while closing):
--     after their own frame the step is redone with the BasicMover rule and
--     `walk` is whether Link moved. The maiden (Ending27, already 15 behind)
--     gets the same walk flag (Tagalong65 / Blind66 read it).
--   * Room / area changes: a history whose key changed (omKey) while Link's
--     world position moved little (a scroll) is carried over (the entries
--     moved into the new room's coordinates) instead of restarting on Link.
--
-- OURS: the history records when Link's position changed (the port has no
-- link_x_vel); a scroll's own frames are not recorded.

local bit = require("bit")
local band, bxor, bor, rshift = bit.band, bit.bxor, bit.bor, bit.rshift

local M = {}

M.LEN, M.LAG = 20, 15          -- the history ring, var1 - 15 == var2
M.CARRY = 64                   -- a key change with Link moved at most this far is a scroll
M.ZELDA = 1
M.CELL_ROOM, M.ZELDA_TYPE = 0x80, 0x76

-- no ROM reads (ExtractA27's EXTRA list wants an extract)
function M.extract() return { v = 1 } end

-- ------------------------------------------------------------ the history
-- Link's world position and the origin of the coordinates the port keeps
local function origin(game)
  if game.state == "room" and game.interior then
    local r = game.interior.room
    return "room", (r % 16) * 512, math.floor(r / 16) * 512
  end
  return "ow", 0, 0
end
M.origin = origin

local function worldOf(game) return game.link and game.link.world or "lw" end

-- carry a history over a scroll (key changed, Link moved little); true when carried
function M.carry(game, tr)
  if not (tr and tr.t and game.omKey) then return false end
  local key = game:omKey()
  if tr.key == key then return false end
  local mode, ox, oy = origin(game)
  local lk = game.link
  if tr.m104 ~= mode or tr.w104 ~= worldOf(game) or not tr.ax104 then return false end
  local ax, ay = ox + lk.x, oy + lk.y
  if math.abs(ax - tr.ax104) > M.CARRY or math.abs(ay - tr.ay104) > M.CARRY then return false end
  local dx, dy = tr.ox104 - ox, tr.oy104 - oy
  for i = 0, M.LEN - 1 do
    local e = tr.t[i]
    if e then e[1], e[2] = e[1] + dx, e[2] + dy end
  end
  if tr.lx then tr.lx, tr.ly = tr.lx + dx, tr.ly + dy end
  tr.key, tr.ox104, tr.oy104 = key, ox, oy
  tr.carried104 = (tr.carried104 or 0) + 1
  return true
end

-- remember where Link is (for the next frame's carry test)
function M.mark(game, tr)
  if not tr then return end
  local mode, ox, oy = origin(game)
  tr.m104, tr.w104, tr.ox104, tr.oy104 = mode, worldOf(game), ox, oy
  tr.ax104, tr.ay104 = ox + game.link.x, oy + game.link.y
end

-- Follower_BasicMover's step after a frame that recorded (v1 moved) or not
function M.basicStep(tr, recorded, v2)
  tr.v2 = v2
  if recorded and (tr.v1 - M.LAG) % M.LEN == tr.v2 then tr.v2 = (tr.v2 + 1) % M.LEN end
  tr.walk = recorded and true or false
end

-- av: 4 standing, (frame & 8) >> 1 walking, frame & 4 running
function M.av(game, walk)
  if not walk then return 4 end
  local fc = game.frame or 0
  if game.dash then return band(fc, 4) end
  return rshift(band(fc, 8), 1)
end

-- ------------------------------------------------------------ Zelda
local function zInit(game)
  local lk = game.link
  local t = {}
  for i = 0, M.LEN - 1 do t[i] = { lk.x, lk.y - (lk.z or 0), lk.facing or 2 } end
  game.zf104 = { t = t, v1 = 0, v2 = 0, key = game.omKey and game:omKey() or "?", walk = false }
  game.zf104Inits = (game.zf104Inits or 0) + 1
  return game.zf104
end

-- A:updateFollower: Zelda's history (Follower_CheckGameMode + BasicMover)
function M.updateZelda(actors)
  local game = actors.game
  if game.progress.zelda ~= 1 then actors.follower = nil; game.zf104 = nil return end
  local lk = game.link
  local tr = game.zf104
  if tr and tr.key ~= (game.omKey and game:omKey() or "?") and not M.carry(game, tr) then tr = nil end
  if not tr then tr = zInit(game) end
  local moved = tr.lx ~= nil and (tr.lx ~= lk.x or tr.ly ~= lk.y)
  tr.lx, tr.ly = lk.x, lk.y
  if moved then
    tr.v1 = (tr.v1 + 1) % M.LEN
    tr.t[tr.v1] = { lk.x, lk.y - (lk.z or 0), lk.facing or 2 }
  end
  M.basicStep(tr, moved, tr.v2)
  M.mark(game, tr)
  local p = tr.t[tr.v2]
  actors.follower = { x = p[1], y = p[2], facing = p[3], moving = tr.walk, f104 = true }
  return actors.follower
end

-- the frame Tagalong_Draw shows for follower f at history entry p
function M.frameOf(game, p, walk)
  local d = math.floor((p[3] or 2) / 2)
  if d < 0 or d > 3 then d = 1 end
  return d + M.av(game, walk), d
end

-- Tagalong_Draw for Zelda (follower 1) at screen spot (x, y) = the entry - camera
function M.drawZelda(game, spr, x, y)
  local tr = game.zf104
  local tb = require("src.zelda.alttp.Smiths").tabs(game)
  if not (tr and tb and tb.tagDma and tb.tagXY and spr and spr.followerImage and love and love.graphics) then return false end
  local p = tr.t[tr.v2]
  if not p then return false end
  local frame = M.frameOf(game, p, tr.walk)
  local d = tb.tagDma
  local dma6, dma7, fl = d[frame * 3 + 1], d[frame * 3 + 2], d[frame * 3 + 3]
  local xy = tb.tagXY[frame + rshift(tb.tagOffs[M.ZELDA + 1] or 0, 3) + 1]
  if not (dma6 and dma7 and fl and xy) then return false end
  local pal = tb.tagPals[M.ZELDA + 1] or 4
  local function tile(var, hfl, tx, ty)
    local im = spr:followerImage(var, pal)
    if not im then return end
    local hf, vf = band(hfl, 0x40) ~= 0, band(hfl, 0x80) ~= 0
    love.graphics.draw(im, tx + (hf and 16 or 0), ty + (vf and 16 or 0), 0, hf and -1 or 1, vf and -1 or 1)
  end
  -- body (0x22) then head (0x20) over it
  tile(dma7, band(fl, 0x0F) * 16, x + xy[4], y + xy[3] + 8)
  tile(dma6, band(fl, 0xF0), x + xy[2], y + xy[1])
  game.zf104Frame = frame
  game.zf104Draws = (game.zf104Draws or 0) + 1
  return true
end

-- ------------------------------------------------------------ the prison Zelda
-- Zelda_InCell: head = Sprite_DirectionToFaceLink ^ 3; Sprite_TrackBodyToHead
function M.faceLink(a, lk, fc)
  local dx = lk.x - a.x
  local dy = lk.y + 8 - a.y
  local head
  if math.abs(dx) >= math.abs(dy) then head = dx < 0 and 2 or 3 else head = dy < 0 and 0 or 1 end
  a.head = head
  local D = a.dir or 1
  if head ~= D then
    if band(fc, 0x1F) ~= 0 then return D end
    if band(bxor(head, D), 2) == 0 then
      a.dir = bxor(band(bor(rshift(bxor(a.index or 0, fc), 5), 2), 3), band(head, 2))
      return a.dir
    end
  end
  a.dir = head
  return head
end

-- ------------------------------------------------------------ the other followers
-- (name of the game field, follower ids it serves, whether its own rule closes in)
M.TRAILS = {
  { "smTrail", { [7] = true, [8] = true }, true },     -- Smiths: frog / dwarf
  { "kkTrail", { [10] = true }, true },                -- Kiki46
  { "sbTrail", { [13] = true }, true },                -- Games31: the super bomb
  { "maidenTrail", { [6] = true }, false },            -- Ending27: the maiden (15 behind already)
}

local function snapshot(game)
  local s = {}
  local f = game.progress and game.progress.follower or 0
  for i, d in ipairs(M.TRAILS) do
    local tr = game[d[1]]
    if tr and d[2][f] then
      s[i] = { tr = tr, v1 = tr.v1, v2 = tr.v2, key = tr.key }
    end
  end
  return s
end

-- after the frame: the module's own step redone by the BasicMover rule; a
-- history the module restarted because the room / area key changed while
-- Link only scrolled on is put back (carried into the new coordinates)
local function correct(game, s)
  local lk = game.link
  for i, d in ipairs(M.TRAILS) do
    local p = s[i]
    local tr = game[d[1]]
    if p and tr and tr ~= p.tr and tr.key ~= p.key and M.carry(game, p.tr) then
      game[d[1]] = p.tr
      tr = p.tr
      local moved = tr.lx ~= nil and (tr.lx ~= lk.x or tr.ly ~= lk.y)
      tr.lx, tr.ly = lk.x, lk.y
      if moved then
        tr.v1 = (tr.v1 + 1) % M.LEN
        local e = tr.t[(tr.v1 - 1) % M.LEN]
        tr.t[tr.v1] = { lk.x, lk.y - (lk.z or 0), lk.facing or 2, e and e[4] and (lk.z or 0) or nil }
      end
      M.basicStep(tr, moved, tr.v2)
      M.mark(game, tr)
    elseif p and tr == p.tr and tr.key == p.key then
      local recorded = tr.v1 ~= p.v1
      if d[3] then M.basicStep(tr, recorded, p.v2) else tr.walk = recorded end
      M.mark(game, tr)
    elseif tr then
      tr.walk = false
      M.mark(game, tr)
    end
  end
end
M.snapshot, M.correct = snapshot, correct

-- ------------------------------------------------------------ install
function M.install(G)
  if G.follow104Installed then return end
  G.follow104Installed = true
  local A = require("src.zelda.alttp.Actors")
  function A:updateFollower() return M.updateZelda(self) end
  -- the prison Zelda faces Link (Zelda_InCell); drawZelda takes the follower order
  local up0 = A.update
  function A:update(...)
    local game = self.game
    if game and self.list and self.inside and self.inside.room == M.CELL_ROOM and not game.textBox then
      for _, a in ipairs(self.list) do
        if a.type == M.ZELDA_TYPE and not a.dead and not a.follow then M.faceLink(a, game.link, game.frame or 0) end
      end
    end
    return up0(self, ...)
  end
  local S = require("src.zelda.alttp.Sprites")
  if not S.follow104 then
    S.follow104 = true
    local dz0 = S.drawZelda
    local SD = S.SNES_DIR
    -- drawZelda maps a.dir through SD; CrystalMaiden_Draw's D is a.dir itself (SD is its own inverse: 3 - d)
    function S:drawZelda(a, x, y, frame)
      local d = band(a.dir or 1, 3)
      local b = setmetatable({ dir = SD and (3 - d) or d }, { __index = a })
      return dz0(self, b, x, y, frame)
    end
  end
  -- the frog / dwarf, Kiki, the super bomb, the maiden: BasicMover steps, the walk flag
  local upd0 = G.update
  function G:update(dt, ...)
    local s = (self.progress and (self.progress.follower or 0) ~= 0) and snapshot(self) or nil
    local r = upd0(self, dt, ...)
    if s then correct(self, s) end
    return r
  end
  -- Tagalong65 / Blind66: walking = Link moved this frame (not "behind Link")
  local T65 = require("src.zelda.alttp.Tagalong65")
  if not T65.follow104 then
    T65.follow104 = true
    local d0 = T65.draw
    function T65.draw(game, spr, tr)
      if tr and tr.walk ~= nil then
        local Sm = require("src.zelda.alttp.Smiths")
        local tb = Sm.tabs and Sm.tabs(game)
        if not (tb and tb.tagDma and tb.tagXY and spr and spr.info and spr.info.follower) then return false end
        local q = tr.t and tr.t[tr.v2]
        if not q then return false end
        local d = math.floor((q[3] or 2) / 2)
        if d < 0 or d > 3 then d = 1 end
        local x, y = q[1] - game.cam.x, q[2] - game.cam.y
        if spr.drawShadow then spr:drawShadow(x, y, 0xB7) end
        Sm.drawFollower(spr, tb, T65.FOLLOWER, d, tr.walk, game.dash and (game.frame or 0) or rshift(game.frame or 0, 1), x, y)
        game.tagalong65 = (game.tagalong65 or 0) + 1
        return true
      end
      return d0(game, spr, tr)
    end
  end
  local B66 = require("src.zelda.alttp.Blind66")
  if not B66.follow104 then
    B66.follow104 = true
    local tf0 = B66.trailFrame
    function B66.trailFrame(game, tr)
      if tr and tr.walk ~= nil and tr.t and tr.t[tr.v2] then return (M.frameOf(game, tr.t[tr.v2], tr.walk)) end
      return tf0(game, tr)
    end
  end
end

return M
