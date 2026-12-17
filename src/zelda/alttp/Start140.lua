-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 140: A FILE SAVED BEFORE THE SWORD CONTINUES IN LINK'S HOUSE, AND
-- THE FILE LOAD'S LOCATION MENU (THE GBA'S "START FROM SAVED PLACE").
--
-- Traced on the GBA:
--   * the save (0x080BE220, the routine that copies the game's bytes into
--     the save block; called from SAVE AND QUIT / the game over): `ldrb`
--     +0x165E (sram_progress_indicator, the literal at 0x080BE2AE) and
--     +0x1661 (which_starting_point, 0x080BE2B2), `orrs`, `cmp r0, #0`
--     0x080BE2BC: when both are 0 (no sword yet, nothing set) it writes
--     progress = `movs r0, #1` 0x080BE2C0 and which_starting_point =
--     `movs r1, #7` 0x080BE2C4 (+0x16AC = 1) before the copy;
--   * the starting-point loader 0x08078F64 knows record 7 (`cmp r0, #7`
--     0x080791CC, with progress `cmp r0, #1` 0x080791C2 -> its music byte
--     +0xA46 = 3): record 7 (0x08150D24 + 7 * 0x2C) is Link's house
--     (room 0x104) like record 0, beyond the seven the port read;
--   * Module05_LoadFile (GBA 0x0806A474): progress `cmp r1, #1` 0x0806A53C
--     `bls` and which_starting_point `cmp r0, #5` 0x0806A546 `beq` -> the
--     starting point; otherwise the location menu, module 0x1B: message
--     0x18E (`movs r2, #0xC7` / `lsls #1` 0x0806A514; BMG 0x18B "Start From
--     Saved Place / Start From LINK's House / Start From the Sanctuary"),
--     or with progress > 2 (`cmp r1, #2` 0x0806A54A) and +0x165C set (the
--     Dark World) 0x18F (the literal at 0x0806A558; BMG 0x18C "Start From
--     Saved Place / Start On Pyramid"). Module1B (0x0806B960): choice
--     (+0x1AE2) 0 (`cmp r0, #0` 0x0806B98A) -> the saved place (the place
--     the GBA recorded, 0x080BDE8C: an overworld spot or a palace's
--     entrance); else the follower is dropped and progress > 2 with the Dark
--     World (`cmp r0, #2` 0x0806BC36) -> room 0x20's exit (`movs r0, #0x20`
--     0x0806BC62: the pyramid), the Light World ->
--     kLocationMenuStartPos[choice - 1] (Death104's table) loaded, the old
--     which_starting_point put back. No GBA code passes 0x187 / 0x188 (BMG
--     0x184 / 0x185, the SNES menu with the Mountain Cave).
-- Found (r140, goal 1): a file saved before the sword had no `resume` (the
-- port's startPoint is nil until the uncle) and continued outdoors in front
-- of the house; a Light World file with progress >= 2 went straight to its
-- starting point and a Dark World one straight to the pyramid (Continue101),
-- with no menu.
-- Now: G:save writes which_starting_point 7 (and the resume) when the
-- cartridge would; record 7 is added to roomIdx.startPoints from the import
-- (with Start139's palace / level bytes); the file load shows the GBA's menu
-- on black (Death104's drawing) and runs the choice.
-- OURS: the saved place is the port's saved spot (G:save: Link's spot
-- outdoors, the room's exit spot indoors; the GBA re-enters a palace's
-- entrance -- the port has no entrance resume for a room save); the
-- progress byte the save bumps to 1 is not kept (the port's progress level
-- is still read from the sword / escape); the house's music byte 3 is not
-- used (the port picks the room's music).

local bit = require("bit")
local band = bit.band

local M = { NAME = "start140" }

M.SITES = {
  progLit = 0x080BE2AE, whichLit = 0x080BE2B2,
  ld1 = { 0x080BE2B6, 0x7819 }, ld2 = { 0x080BE2B8, 0x7820 }, orr = { 0x080BE2BA, 0x4308 }, cmp0 = { 0x080BE2BC, 0x2800 },
  st1 = { 0x080BE2C2, 0x7018 }, st2 = { 0x080BE2C6, 0x7021 },
  setProg = 0x080BE2C0, setWhich = 0x080BE2C4,
  ldrProg1 = 0x080791C2, ldrWhich7 = 0x080791CC,
  m5prog = 0x0806A53C, m5old = 0x0806A546, m5dw = 0x0806A54A, m5msg = 0x0806A514, m5msgShl = { 0x0806A516, 0x0052 },
  m5msgDw = 0x0806A558, m5dwFlag = 0x0806A54E,
  m1bChoice = 0x0806B984, m1bSaved = 0x0806B98A, m1bDw = 0x0806BC36, m1bRoom = 0x0806BC62,
}

local F = require("src.zelda.alttp.Fairy123")
local imm8, lit = F.imm8, F.lit

function M.extract(rom, R, check)
  if not (rom and rom.data and rom.u16 and rom.u32 and R and R.startPoints and R.startPointCount and R.entranceLen) then return {} end
  local S = M.SITES
  local function h(a) return rom:u16(a - 0x08000000) end
  local function eq(e) return h(e[1]) == e[2] end
  local t = {}
  t.prog = imm8(rom, S.setProg, 0xFF00, 0x2000)          -- movs r0, #n
  t.which = imm8(rom, S.setWhich, 0xFF00, 0x2100)        -- movs r1, #n
  t.menuProg = imm8(rom, S.m5prog, 0xFF00, 0x2900)       -- cmp r1, #n (bls: no menu)
  t.oldMan = imm8(rom, S.m5old, 0xFF00, 0x2800)          -- cmp r0, #n (beq: no menu)
  t.dwProg = imm8(rom, S.m5dw, 0xFF00, 0x2900)           -- cmp r1, #n (bls: the Light World menu)
  local m = imm8(rom, S.m5msg, 0xFF00, 0x2200)           -- movs r2, #n ; lsls r2, r2, #1
  t.msgId = m and eq(S.m5msgShl) and m * 2 or nil
  t.msgDwId = lit(rom, S.m5msgDw)
  t.room = imm8(rom, S.m1bRoom, 0xFF00, 0x2000)
  local ok = t.prog and t.which and t.menuProg and t.oldMan and t.dwProg and t.msgId and t.msgDwId and t.room
    and lit(rom, S.progLit) == 0x165E and lit(rom, S.whichLit) == 0x1661
    and eq(S.ld1) and eq(S.ld2) and eq(S.orr) and eq(S.cmp0) and eq(S.st1) and eq(S.st2)
    and imm8(rom, S.ldrProg1, 0xFF00, 0x2800) == t.prog and imm8(rom, S.ldrWhich7, 0xFF00, 0x2800) == t.which
    and lit(rom, S.m5dwFlag) == 0x165C and lit(rom, S.m1bChoice) == 0x1AE2
    and imm8(rom, S.m1bSaved, 0xFF00, 0x2800) == 0 and imm8(rom, S.m1bDw, 0xFF00, 0x2800) == t.dwProg
    and t.which >= R.startPointCount and t.which < 16 and t.msgDwId == t.msgId + 1
  if ok then
    -- record `which` as the starting-point loader reads it (palace +0x22, level byte +0x23: Start139's offsets)
    local S139 = require("src.zelda.alttp.Start139")
    local o = R.startPoints + t.which * R.entranceLen
    local room = rom:u16(o)
    local s139 = S139.extract(rom, R)
    if room >= 0x140 or not (s139 and s139.ok) then ok = false
    else
      t.rec = { room = room, y = rom:u16(o + 0x16), x = rom:u16(o + 0x18), main = rom:u8(o + 0x1E),
                palace = rom:u8(o + s139.spPal), plane = rom:u8(o + s139.spPlane), startPoint = t.which }
    end
  end
  if check then check(ok == true, "start140: the save's starting-point rule, record 7 and Module05's location menu (immediates / literals checked)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function tab(game) return game and game.data and game.data.t and game.data.t[M.NAME] end
M.tab = tab
function M.on(game) local t = tab(game) return not M.disabled and t ~= nil and t.ok == true end

-- the GBA's message id -> the port's (BMG) index
function M.bmg(id)
  return require("src.zelda.alttp.Text").bmgIndex(id)
end

-- record `which` in roomIdx.startPoints (once), as the cartridge's loader reads it
function M.addRecord(game)
  local t = tab(game)
  local sps = game.data.roomIdx and game.data.roomIdx.startPoints
  if not (M.on(game) and sps and t.rec) then return false end
  if sps[t.which + 1] then return false end
  if #sps ~= t.which then return false end   -- only right after the port's own records
  local r = {}
  for k, v in pairs(t.rec) do r[k] = v end
  r.start139, r.start140 = true, true
  sps[t.which + 1] = r
  return true
end

local function level(p) return require("src.zelda.alttp.Death104").progressLevel(p) end
M.level = level

-- the save's rule: no sword yet and which_starting_point 0 -> `which` (the house)
function M.saveRule(game, s)
  if not M.on(game) or type(s) ~= "table" or type(s.alttp) ~= "table" then return false end
  local t = tab(game)
  local a = s.alttp
  if a.world == "dw" or (game.link and game.link.world == "dw") then return false end
  local p = game.progress or {}
  if level(p) ~= 0 or (p.startPoint or 0) ~= 0 then return false end
  p.startPoint = t.which                       -- the cartridge writes it in WRAM before the copy
  if type(a.progress) == "table" and a.progress ~= p then a.progress.startPoint = t.which end
  a.resume = { start = t.which }
  M.saves = (M.saves or 0) + 1
  return true
end

-- the saved place G:save keeps (before Continue101 moves a Dark World file to the pyramid)
function M.place(game)
  local out = game.interior and (require("src.zelda.alttp.Interior").exitFor(game.data,
    game.interior.room, game.enteredFrom) or game.interior.outside)
  return { world = out and out.world or game.link.world, x = out and out.x or game.link.x, y = out and out.y or game.link.y }
end

-- Module05_LoadFile's menu for this file: nil (no menu) or { msg = BMG index, dw = bool }
function M.menuFor(game, sv)
  local t = tab(game)
  if not (M.on(game) and type(sv) == "table") then return nil end
  local p = game.progress or {}
  local lv = level(p)
  if lv <= t.menuProg then return nil end
  if (p.startPoint or 0) == t.oldMan then return nil end
  local dw = sv.world == "dw"
  if dw and lv > t.dwProg then return { msg = M.bmg(t.msgDwId), dw = true } end
  if dw then return nil end
  if not (type(sv.resume) == "table" and sv.resume.start) then return nil end
  return { msg = M.bmg(t.msgId), dw = false }
end

-- Module1B's choice
function M.pick(game, choice, menu, sv)
  local t = tab(game)
  local lk = game.link
  M.lastChoice = choice
  if choice == 0 then
    -- the saved place
    local pl = type(sv.place140) == "table" and sv.place140 or nil
    if menu.dw and pl and pl.world and pl.x and pl.y then
      lk.world, lk.x, lk.y, lk.facing = pl.world, pl.x, pl.y, 2
    end
    -- Light World: the saved spot is where G.new put Link
  else
    if game.progress then game.progress.follower = 0 end
    if not menu.dw then
      local D = require("src.zelda.alttp.Death104")
      local dt = D.T(game)
      local sp = game.progress and game.progress.startPoint or 0
      local pick = dt and dt.startPos[choice] or sp
      game:enterStart(pick, nil)
      if game.progress then game.progress.startPoint = sp end   -- which_starting_point put back
      M.lastPick = pick
    end
    -- Dark World: room 0x20's exit (the pyramid) is where Continue101 put the file
  end
  if game.area == nil or not game.interior then
    game.area = game.ow:area(game:screen())
    game.cam = game:cameraFor(game.area)
  end
  game.music:playForScreen(game.area.parent, game.link.world)
  M.picks = (M.picks or 0) + 1
end

function M.install(G)
  if G.start140Installed then return end
  G.start140Installed = true
  local save0 = G.save
  function G:save(...)
    local pl = M.on(self) and self.link and M.place(self) or nil
    local s = save0(self, ...)
    if pl and type(s) == "table" and type(s.alttp) == "table" then
      s.alttp.place140 = pl
      M.saveRule(self, s)
    end
    return s
  end
  local es0 = G.enterStart
  function G:enterStart(i, entranceId)
    M.addRecord(self)
    return es0(self, i, entranceId)
  end
  local ri0 = G.resumeIndoors
  function G:resumeIndoors(...)
    local sv = type(self.opts.save) == "table" and self.opts.save.alttp
    local menu = M.menuFor(self, sv)
    if menu and self.showMessage and self:showMessage(menu.msg) then
      self.spawnSelect104 = true    -- Death104 draws the menu on black
      M.menus = (M.menus or 0) + 1
      self.onTextDone = function(g)
        g.spawnSelect104 = nil
        M.pick(g, g.lastChoice or 0, menu, sv)
      end
      return true
    end
    return ri0(self, ...)
  end
end

return M
