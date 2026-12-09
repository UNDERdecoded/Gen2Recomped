-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 119: THE HAMMER'S OTHER TILES, THE CUT KINDS FROM THE CARTRIDGE.
--
-- Round 118 ran Overworld_ToolAndTileInteraction's hammer part (0x0808C340)
-- at import and kept every tile it changes (data.t.tiles118.hammer), but the
-- port's hammer only drove pegs in. On the GBA the hammer part tests the peg
-- first (sound, the peg handler 0x0808D3EC, the peg-down tile) and then three
-- more tiles; each of those is smashed like a cut bush: its own sound
-- (0x0812A324), the replacement tile (0x0808C1B4), the terrain kind stored at
-- +0x1736 and handed to the debris (0x080C34C4) and the drop (0x08116C98).
--
-- Here the same routine runs again with the tile test hooked, but the draw no
-- longer ends the run: what is recorded per tile is the sound id(s) asked for,
-- the tile drawn and the kind handed to the debris call. The sword part
-- (0x0808C57C, the shovel flag 0, each sword byte) is run the same way for the
-- kinds of what the sword cuts -- they replace Drops.CUT_KIND (bush 2, the
-- dark bush 4, thick grass 3; the sign the better swords cut gives kind 0x10,
-- which the hand-copied map missed: a cut sign's debris was a bush's).
--
-- At run time (Tools.useFrame wrapped): the hammer's hit frame (the swing's
-- step 1, Tools' own point Link + kDoSwordInteractionWithTiles[3]) that did
-- not drive a peg in smashes the tile at the point if it is one of the
-- hammer's: the tile change (Escape's owTileChange: secrets / the room patch),
-- the drop and the debris of its kind, its sound. A peg driven in plays its
-- sound too (the port's Peg81 only played the puzzle's).

local bit = require("bit")
local band = bit.band

local M = { NAME = "tiles119" }

M.A = {
  ancKind = 0x080C34C4,   -- the debris call, r0 = the kind (+0x1736)
  sound = 0x0812A324,
}

local function count(t) local n = 0 for _ in pairs(t or {}) do n = n + 1 end return n end

-- one run of `entry` with only `tile` answering: sounds, the drawn tile, the kind
function M.run(romStr, entry, preset, tile)
  local FR = require("src.zelda.alttp.FrontRun")
  local T8 = require("src.zelda.alttp.Tiles118")
  local A8 = T8.A
  local S = FR.new(romStr)
  local r = S.r
  for a, v in pairs(preset or {}) do
    if a >= 0x03000000 then S.iw[(a - 0x03000000) % 0x8000] = v else S.ew[(a - 0x02000000) % 0x40000] = v end
  end
  local out = { sounds = {} }
  local function ret() r[15] = r[14] - r[14] % 2; return true end
  for _, a in pairs(A8.skip) do S.hooks[a] = ret end
  S.hooks[A8.test] = function()
    r[0] = (tile and r[0] == tile * 4) and 1 or 0
    return ret()
  end
  S.hooks[M.A.sound] = function() out.sounds[#out.sounds + 1] = r[0]; return ret() end
  S.hooks[A8.draw] = function() out.draw = math.floor(r[0] / 4); return ret() end
  S.hooks[A8.rock] = function() out.rock = r[0]; error("tiles119 done", 0) end
  S.hooks[M.A.ancKind] = function() out.kind = band(r[0], 0xFF); error("tiles119 done", 0) end
  r[13] = 0x03007E00
  pcall(S.call, entry + 1, 200000)
  return out
end

-- { [tile] = { draw, kind, sound } } for the tiles of a mapping (Tiles118's)
function M.details(romStr, entry, preset, tiles)
  local d = {}
  for from in pairs(tiles or {}) do
    local o = M.run(romStr, entry, preset, from)
    d[from] = { draw = o.draw, kind = o.kind, sound = o.sounds[1] }
  end
  return d
end

function M.extract(rom, R, check)
  if not (rom and rom.data and R) then return {} end
  local T8 = require("src.zelda.alttp.Tiles118")
  local t8 = T8.extract(rom, R, check)
  if not (t8 and t8.hammer and t8.sword) then check(false, "tiles119: needs tiles118") return {} end
  local s = rom.data
  local A8 = T8.A
  local t = { hammer = M.details(s, A8.hammer, {}, t8.hammer), kinds = {} }
  -- the peg: the hammer's first tile (Tiles118 kept it as t8.peg)
  local pegId
  for id in pairs(t8.peg or {}) do pegId = id end
  t.peg = pegId
  local ok = pegId ~= nil and t.hammer[pegId] ~= nil and t.hammer[pegId].sound ~= nil and t.hammer[pegId].kind == nil
  local smash = 0
  for id, e in pairs(t.hammer) do
    ok = ok and e.draw == t8.hammer[id]
    if id ~= pegId then
      smash = smash + 1
      ok = ok and e.kind ~= nil and e.sound ~= nil
      t.kinds[id] = e.kind
    end
  end
  ok = ok and smash >= 1
  -- the sword's cuts per sword byte: the kinds (the dig tiles hand no kind)
  local swordByteAddr = 0x02002300 + t8.swordByte
  for lv = 0, 4 do
    local det = M.details(s, A8.sword, { [A8.base + A8.shovelFlag] = 0, [swordByteAddr] = lv }, t8.sword[lv])
    for id, e in pairs(det) do
      ok = ok and e.draw == t8.sword[lv][id]
      if e.kind then
        ok = ok and (t.kinds[id] == nil or t.kinds[id] == e.kind)
        t.kinds[id] = e.kind
      end
    end
  end
  ok = ok and count(t.kinds) >= count(t8.sword[0])
  if not ok then check(false, "tiles119: the hammer / sword tile kinds and sounds") return {} end
  check(true, "tiles119: the hammer / sword tile kinds and sounds")
  return t
end

-- ------------------------------------------------------------ run time
local function T(game) return game.data and game.data.t and game.data.t.tiles119 end
M.T = T

local function fill(dst, src)
  for k in pairs(dst) do dst[k] = nil end
  for k, v in pairs(src or {}) do dst[k] = v end
end

-- Drops.CUT_KIND (filled in place: callers index it by identity)
function M.bind(game)
  local t = T(game)
  if not (t and t.kinds) or M.bound == t then return t and t.kinds and t end
  M.bound = t
  fill(require("src.zelda.alttp.Drops").CUT_KIND, t.kinds)
  return t
end

-- the hammer's smash map: its tiles except the peg (Tools' own step)
function M.smashMap(t)
  local m = {}
  for id, e in pairs(t.hammer or {}) do if id ~= t.peg and e.draw then m[id] = e.draw end end
  return m
end

local function sfx(game, id)
  if id then pcall(require("src.zelda.alttp.Sfx").start, game, id, "hammer119") end
end

-- the peg driven in: its sound (once a frame)
function M.pegSound(game)
  local t = T(game)
  if not (t and t.peg and t.hammer[t.peg]) then return end
  game.pegSfx119 = game.frame
  sfx(game, t.hammer[t.peg].sound)
end

-- the hit frame that drove no peg in: smash the tile at the hammer's point
function M.smash(game)
  local t = M.bind(game)
  if not t or game.interior then return false end
  require("src.zelda.alttp.Tiles118").bind(game)
  local f = require("src.zelda.alttp.OwSword").tileOffset(game, 3)
  if not f or not game.owTileChange then return false end
  local lk = game.link
  local x, y = lk.x + f[1], lk.y + f[2]
  -- r120: RevealSecret's chime waits for the hammer's own sound (0x0808C440 before 0x0808C456)
  local S120 = package.loaded["src.zelda.alttp.Secret120"]
  if S120 then S120.defer(game) end
  if not game:owTileChange(x, y, M.smashMap(t)) then if S120 then S120.flush(game) end return false end
  local from = game.lastCutFrom
  local e = t.hammer[from] or {}
  local kind = e.kind or t.kinds[from] or 2
  local tx, ty = math.floor(x / 16) * 16, math.floor(y / 16) * 16
  sfx(game, e.sound)
  if S120 then S120.flush(game) end
  if game.terrainDrop then game:terrainDrop(kind, game.lastSecret, tx, ty) end
  if game.spawnDebris then game:spawnDebris(kind, tx, ty) end
  game.hammerSmashes119 = (game.hammerSmashes119 or 0) + 1
  game.lastSmash119 = { from = from, kind = kind, sound = e.sound, x = tx, y = ty, frame = game.frame }
  return true
end

function M.install(G)
  if G.tiles119Installed then return end
  G.tiles119Installed = true
  -- the peg's own sound comes first (0x0808C376), then the peg handler's (Peg81's puzzle sounds)
  local P = require("src.zelda.alttp.Peg81")
  if not P.tiles119Wrapped then
    P.tiles119Wrapped = true
    local hammered0 = P.hammered
    function P.hammered(game, x, y)
      if not M.disabled and T(game) then M.pegSound(game) end
      return hammered0(game, x, y)
    end
  end
  local TL = require("src.zelda.alttp.Tools")
  if TL.tiles119Wrapped then return end
  TL.tiles119Wrapped = true
  local use0 = TL.useFrame
  function TL.useFrame(game, u)
    -- the hammer's hit: its step goes 0 -> 1 on this frame (Tools.useFrame)
    local hit = u and u.kind == "hammer" and (u.t or 0) == 0 and (u.delay or 0) - 1 < 0
    local pegs0 = game.pegsHammered or 0
    local r = use0(game, u)
    if hit and not M.disabled and T(game) then
      M.bind(game)
      if (game.pegsHammered or 0) > pegs0 then
        if game.pegSfx119 ~= game.frame then M.pegSound(game) end
      else
        M.smash(game)
      end
    end
    return r
  end
  -- the kinds also for the sword's own cuts (bound on the first frame with the data)
  local upd0 = G.update
  if upd0 then
    function G:update(dt)
      if not M.bound and T(self) then M.bind(self) end
      return upd0(self, dt)
    end
  end
end

return M
