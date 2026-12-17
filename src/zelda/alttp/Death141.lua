-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 141: THE GAME OVER'S CONTINUE AS THE GBA RUNS IT -- MODULE05'S
-- "START FROM SAVED PLACE" MENU WITH THE PLACE THE GAME LAST RECORDED.
--
-- Traced on the GBA:
--   * Death_Func15 (0x080B128C) adds 1 to +0xA18 (the literal of
--     0x080B13AA) and, indoors in a palace (+0xAB2 not `cmp r0, #n`
--     0x080B13E0) without Zelda following (`cmp r0, #n` 0x080B13D6), clears
--     +0xB52 (the literal of 0x080B13E4); otherwise +0xB52 holds the health
--     after death. It ends in module 5.
--   * Module05_LoadFile (0x0806A474): +0xA18 (the literal of 0x0806A522) set
--     and +0xB52 (the literal of 0x0806A52C) clear -> no menu (the palace's
--     entrance); otherwise Start140's rule: progress > 1, not the old man's
--     starting point -> message 0x18E (BMG 0x18B: "Start From Saved Place /
--     LINK's House / the Sanctuary") or, Dark World with progress > 2, 0x18F
--     (BMG 0x18C: "Saved Place / Start On Pyramid"); Module1B: choice 0 ->
--     the saved place, else kLocationMenuStartPos / the pyramid.
--   * The saved place is what 0x080BDE8C copies (Link's spot, the room, the
--     area, the indoors flag, the scroll): called by the save (0x080BE204),
--     a starting-point change (0x080BE9AA) and the area / entrance ends of
--     the overworld modules through 0x080BE9C8 (0x080BE9E0; not in room
--     `cmp r0, #0` 0x080BE9D2 with area `cmp r0, #n` 0x080BE9DC).
-- Found: Death104 showed the SNES menus 0x184 / 0x185 (BMG; with the
-- Mountain Cave, which no GBA code passes), and a Dark World death went
-- straight to the pyramid (Save103).
-- Now: a Light World death shows BMG 0x18B, a Dark World one past progress 2
-- BMG 0x18C (after Save103's pyramid continue); choice 0 puts Link at the
-- recorded place, the others as Module1B.
-- OURS: the place is recorded when Link enters an overworld area (scroll or
-- exit end: his spot) or an interior from outdoors (its entrance); a file's
-- first place is its save's (Start140's place140); the area-0x5B / room-0
-- exception (Ganon's pyramid fall) is not taken (the port has no fall
-- there).

local bit = require("bit")
local band = bit.band

local M = { NAME = "death141" }

M.SITES = {
  incLit = 0x080B13AA, zeldaCmp = 0x080B13D6, palCmp = 0x080B13E0, zeroLit = 0x080B13E4,
  m5death = 0x0806A522, m5hp = 0x0806A52C,
  recSave = 0x080BE204, recSp = 0x080BE9AA, recArea = 0x080BE9E0, recRoomCmp = 0x080BE9D2, recAreaCmp = 0x080BE9DC,
}
M.RECORD = 0x080BDE8C

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local S = M.SITES
  local t = {}
  local ok = lit(rom, S.incLit) == 0xA18 and lit(rom, S.zeroLit) == 0xB52
    and lit(rom, S.m5death) == 0xA18 and lit(rom, S.m5hp) == 0xB52
  t.zelda = imm8(rom, S.zeldaCmp, 0xFF00, 0x2800)
  t.noPalace = imm8(rom, S.palCmp, 0xFF00, 0x2800)
  t.recRoom = imm8(rom, S.recRoomCmp, 0xFF00, 0x2800)
  t.recArea = imm8(rom, S.recAreaCmp, 0xFF00, 0x2800)
  ok = ok and t.zelda and t.noPalace and t.recRoom and t.recArea
    and blTarget(rom, S.recSave) == M.RECORD and blTarget(rom, S.recSp) == M.RECORD and blTarget(rom, S.recArea) == M.RECORD
  if check then check(ok == true, "death141: Death_Func15's continue bytes, Module05's death test, the place recorder's callers (literals / immediates / calls checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T
function M.on(game)
  local S140 = require("src.zelda.alttp.Start140")
  local D104 = require("src.zelda.alttp.Death104")
  return not M.disabled and T(game) ~= nil and S140.on(game) and D104.T(game) ~= nil
end

-- ------------------------------------------------------------ the place
-- the recorded place now (a file's first one is its save's)
function M.place(game)
  if game.place141 then return game.place141 end
  local sv = type(game.opts) == "table" and type(game.opts.save) == "table" and game.opts.save.alttp
  local pl = type(sv) == "table" and type(sv.place140) == "table" and sv.place140 or nil
  if pl and pl.world and pl.x and pl.y then return { world = pl.world, x = pl.x, y = pl.y, from = "save" } end
  return nil
end

-- one frame's recording (after the frame's update)
function M.track(game)
  local st = game.state
  local prev = game.track141
  game.track141 = st
  if st == "play" and game.area and not game.scroll and game.link then
    local key = (game.link.world or "lw") .. ":" .. tostring(game.area.parent)
    if prev ~= "play" or key ~= game.place141Key then
      game.place141 = { world = game.link.world, x = game.link.x, y = game.link.y, from = "area" }
      game.place141Key = key
      game.places141 = (game.places141 or 0) + 1
    end
  elseif st == "room" and prev == "play" and game.interior then
    local id = game.interior.entranceId
    if id then
      game.place141 = { world = game.link.world, entrance = id, from = "entrance" }
      game.place141Key = nil
      game.places141 = (game.places141 or 0) + 1
    end
  end
end

-- Link put at a recorded place
function M.toPlace(game, pl)
  if not pl then return false end
  if game.dropCarry then game:dropCarry() end
  game.blink, game.recoil, game.swing = 0, nil, nil
  if game.actors then game.actors.room = nil end
  if pl.entrance then
    game.link.world = pl.world or game.link.world
    game:enterRoom(pl.entrance)
    game.enteredFrom = nil
  else
    local lk = game.link
    lk.world, lk.x, lk.y, lk.facing = pl.world, pl.x, pl.y, 2
    game.state = "play"
    game.interior, game.roomImages, game.roomScroll = nil, nil, nil
    game.owActors, game.oweState, game.drops = nil, nil, nil
    if game.syncKeys then game:syncKeys() end
    game.area = game.ow:area(game:screen())
    game.cam = game:cameraFor(game.area)
    game.exitWalk = nil
    if game.music and game.music.playForScreen then game.music:playForScreen(game.area.parent, lk.world) end
  end
  M.toPlaces = (M.toPlaces or 0) + 1
  return true
end

-- ------------------------------------------------------------ the menu
-- Module05's menu after a death: nil (none) or { msg = BMG, dw = bool }
function M.menuFor(game, world)
  if not M.on(game) then return nil end
  local S140 = require("src.zelda.alttp.Start140")
  local s = S140.tab(game)
  local p = game.progress or {}
  local lv = S140.level(p)
  if lv <= s.menuProg or (p.startPoint or 0) == s.oldMan then return nil end
  if world == "dw" then
    if lv > s.dwProg then return { msg = S140.bmg(s.msgDwId), dw = true } end
    return nil
  end
  return { msg = S140.bmg(s.msgId), dw = false }
end

local function showMenu(game, menu, onPick)
  if not (game.showMessage and game:showMessage(menu.msg)) then return false end
  game.spawnSelect104 = true   -- Death104 draws the menu on black
  game.menu141 = menu
  M.menus = (M.menus or 0) + 1
  game.onTextDone = function(g)
    g.spawnSelect104, g.menu141 = nil, nil
    local c = g.lastChoice or 0
    M.lastChoice = c
    onPick(g, c)
  end
  return true
end

-- Death104.continueAt with the GBA's menu (Light World)
function M.continueAt(game, old)
  if not M.on(game) then return old(game) end
  local D104 = require("src.zelda.alttp.Death104")
  local t4 = D104.T(game)
  local p = game.progress or {}
  local sp = p.startPoint or 0
  local menu = M.menuFor(game, "lw")
  if not menu then return old(game) end
  local pl = M.place(game)
  local ok = showMenu(game, menu, function(g, c)
    if c == 0 and pl then
      M.toPlace(g, pl)
    else
      if c == 0 then c = 1 end   -- no place recorded (a file never saved, never moved): the house
      g:enterStart(t4.startPos[c] or sp, g.interior and g.interior.entranceId)
      g.progress.startPoint = sp   -- Module1B puts which_starting_point back
      M.lastPick = t4.startPos[c]
    end
    M.picks = (M.picks or 0) + 1
  end)
  if not ok then return old(game) end
  return true
end

function M.install(G)
  if G.death141Installed then return end
  G.death141Installed = true
  local D104 = require("src.zelda.alttp.Death104")
  local ca0 = D104.continueAt
  D104.continueAt = function(game) return M.continueAt(game, ca0) end
  -- the place recorder
  local up0 = G.update
  function G:update(...)
    local r = up0(self, ...)
    if not M.disabled and T(self) then M.track(self) end
    return r
  end
  -- a Dark World death: the menu after Save103's pyramid continue
  local S103 = require("src.zelda.alttp.Save103")
  local go0 = G.updateGameOver
  if go0 then
    function G:updateGameOver(...)
      local before = S103.pyramid or 0
      local r = go0(self, ...)
      if (S103.pyramid or 0) > before and not self.gameOver and M.on(self) then
        local menu = M.menuFor(self, "dw")
        local pl = M.place(self)
        if menu then
          showMenu(self, menu, function(g, c)
            if c == 0 and pl then M.toPlace(g, pl) end   -- else the pyramid, where Save103 put Link
            M.picks = (M.picks or 0) + 1
          end)
        end
      end
      return r
    end
  end
end

return M
