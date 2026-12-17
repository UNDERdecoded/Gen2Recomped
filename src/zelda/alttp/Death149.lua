-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 149: THE GAME OVER'S REST -- LINK'S SPIN, THE GAME OVER LETTERS AND
-- THE SAVE / CONTINUE MENU, FROM MODULE 0x12'S OWN CODE.
--
-- Traced (module 0x12 run a frame at a time in a scratch FrontRun, scratch
-- go149.lua; Death148 covers the fades):
--   * Link's spin: the death init 0x080AF204 sets his facing +0x16D5 (`movs
--     r0, #2` 0x080AF20E: down) and +0x17FD = 1; 0x080AF310 steps +0x1796
--     each time its timer +0x1794 runs out and puts the step's pose in
--     +0x1793 (the table at the literal of 0x080AF34A, its timers at the
--     literal of 0x080AF356); LinkOam (0x080A42A4) takes, with +0x17FD & 1,
--     pose row `movs r5, #0x1b` (0x080A42BE) and the pose +0x1793.
--   * State 6 (0x080B0FAC) loads the letters' OBJ tiles (0x0812FA28, set
--     +0xCA2 = 0xF); state 7 (0x080B1841) runs the letters' routine from the
--     table at the literal of 0x080B1868 by +0xE15: the eight letters fly in
--     from the right one after another to a pile, sound 0x2C, then spread out
--     to "GAME OVER" (8 x 16 letters, two 8 x 8 OBJ each, the field's sprite
--     palette 6); +0xE15 = 0 ends the state.
--   * State 8 (0x080B1020): +0xA02 = `movs r1, #2` (0x080B1076) and the
--     message mode 2 (0x081296D8): message `movs r0, #3` (0x081296E2), the
--     window word at the literal of 0x081296F4 (row 12 / column 8, no border),
--     five message steps (all three lines on that frame: "Save And Continue /
--     Save And Quit / Continue Without Saving").
--   * State 9 (0x080B10E0), before a choice: the fairy cursor 0x080B165C (OAM
--     slot `movs r0, #0x14`, x `movs r0, #0x2d`, y = the table at the literal
--     of 0x080B1670 [cursor +0x9E8] - `subs r0, #0x1c`, char = the table at
--     the literal of 0x080B1694 [(frame +0x996 & 8) >> 3], flags 0xF0 << 7,
--     16 x 16); SELECT (new keys & `movs r3, #4`) moves down with a wrap;
--     otherwise +0xA02 counts down to 1 and then the held d-pad (+0x545 &
--     `movs r0, #0xc`; DOWN = 4) moves the cursor (wrap), +0xA02 = `movs r1,
--     #0xc`, sound `movs r0, #0x45`; A / B / START (new keys & 1 / 2 / 8):
--     sound `movs r0, #0xf`, and with the cursor <= `cmp r0, #1` (0x080B1228)
--     the menu's map cleared and message 0xC8 << 1 ("Now saving... / Do not
--     turn the power off."), else (Continue Without Saving) Death_Func15 at
--     once. After the saving message, +0x9EC counts to `cmp r0, #0x28`
--     (0x080B1130) and Death_Func15 (0x080B128C) runs: cursor `cmp r0, #1`
--     (0x080B13BE) saves (`bl` 0x080BE220 at 0x080B14EE) and resets
--     (SoftReset); cursor 0 saves (`bl` 0x080BE220 at 0x080B148C) and
--     continues (module 5); cursor 2 continues without saving.
-- Found: the port kept Link's last picture through the death, drew no GAME
-- OVER letters and no menu: the continue followed the red fade at once
-- (r148 OURS), so there was no Save And Quit and no Continue Without Saving
-- after a death, and every continue was unsaved.
-- Now: the import runs the module (FrontRun) to the menu and keeps per frame
-- Link's pose, the letters' OBJ and their sounds, and the letters' tiles; the
-- game over draws them, then the menu with the cartridge's window, fairy,
-- keys, sounds and waits; the choice saves through the runtime's save
-- (Start143.save) and quits through the runtime's restart (as START -> Quit's
-- SoftReset), or continues as before (Death141 / Save103 / Deaths109).
-- OURS: the spin's step-13 extra OBJ (char 0x5A at Link) is not drawn; the
-- saving message's box opens two frames after the choice (traced: +0x1ACC
-- 0 -> 2), its letters by the port's text box.

local bit = require("bit")
local band, bor, rshift, lshift = bit.band, bit.bor, bit.rshift, bit.lshift

local M = { NAME = "death149" }

M.SITES = {
  modLit = 0x080B172A, table = 0x0816E924, st7 = 0x080B1841, st8 = 0x080B1021, st9 = 0x080B10E1,
  lettersLit = 0x080B1868, entry = 0x080B1728,
  menuMsg = 0x081296E2, windowLit = 0x081296F4, a02init = 0x080B1076,
  fairySlot = 0x080B16A6, fairyX = 0x080B166C, fairyYLit = 0x080B1670, fairyYSub = 0x080B167C, fairyCharLit = 0x080B1694,
  frameLit = 0x080B1684, frameMask = 0x080B168A, fairyFlags = 0x080B169A, fairySize = 0x080B16A2,
  selMask = 0x080B115E, newLit = 0x080B1158, heldLit = 0x080B117A, heldMask = 0x080B1180, rep = 0x080B11D2, moveSnd = 0x080B11D6,
  okA = 0x080B11E6, okB = 0x080B11EA, okStart = 0x080B11F4, okSnd = 0x080B1202, saveMsg = 0x080B123E, saveCmp = 0x080B1228,
  wait = 0x080B1130, quitCmp = 0x080B13BE, save0 = 0x080B148C, save1 = 0x080B14EE, saveFn = 0x080BE220,
  oamRow = 0x080A42BE, oamFlagLit = 0x080A42A4, oamFlagMask = 0x080A42AA, oamPoseLit = 0x080A42B2,
  faceLit = 0x080AF208, face = 0x080AF20E,
  player = 0x0812A324, pan = 0x080BEA28, song = 0x08134708, lz = 0x08135B8C, msgInit = 0x081295F4, conv = 0x08130D9C,
}
local B = 0x03002230
local CAP = 600
local MOVS0, MOVS1, MOVS3, MOVS5, CMP0, SUBS0 = 0x2000, 0x2100, 0x2300, 0x2500, 0x2800, 0x3800

-- module 0x12 run from its first frame to two frames past the menu: per call c (0-based) the state, Link's pose (with
-- +0x17FD & 1), the letters' OBJ (slots below the fairy's), the sounds; the letters' tiles from OBJ VRAM
function M.run(bytes, fairySlot)
  local FR = require("src.zelda.alttp.FrontRun")
  local S = FR.new(bytes)
  local r = S.r
  local function ret() r[15] = r[14] - r[14] % 2; return true end
  local fr = 0
  local snd = {}
  local S2 = M.SITES
  S.hooks[S2.player] = function() snd[#snd + 1] = { fr, r[0] }; return ret() end
  S.hooks[S2.pan] = function() snd[#snd + 1] = { fr, r[0] }; return ret() end
  S.hooks[S2.song] = ret
  S.hooks[S2.lz] = ret
  for i = 0, 511 do local v = i % 32; S.w16(0x02000C00 + i * 2, v + v * 32 + v * 1024); S.w16(0x02001000 + i * 2, v + v * 32 + v * 1024) end
  -- the master palettes converted at the identity level (the port curves the picture itself); the OBJ half of the
  -- working palette marked (bit 15) to see what state 6 loads
  S.w8(0x03000007, 0)
  if not pcall(S.call, S2.conv, S.steps + 4000000) then return nil end
  for i = 0x100, 0x1FF do S.w16(0x02000C00 + i * 2, 0x8000) end
  S.w8(B + 0x98E, 1)   -- English
  if not pcall(S.call, S2.msgInit, S.steps + 2000000) then return nil end
  S.w8(0x03000006, 1)
  S.w8(B + 0x9AD, 0)
  local out = { st = {}, pose = {}, letters = {}, snd = {}, tiles = {} }
  local cont, menu
  for c = 0, CAP do
    fr = c
    for i = 0, 0x3FF do S.w8(0x03002780 + i, 0) end
    local ok = pcall(S.call, S2.entry, S.steps + 30000000)
    if not ok then return nil end
    local st = S.r8(B + 0x9AD)
    out.st[c] = st
    if band(S.r8(B + 0x17FD), 1) ~= 0 then out.pose[c] = S.r8(B + 0x1793); out.face = out.face or S.r8(B + 0x16D5) end
    if st >= 7 and not cont then
      cont = c
      -- the OBJ colours state 6 loaded (palette -> { [index] = colour })
      out.objPal = {}
      for i = 0x100, 0x1FF do
        local v = S.r16(0x02000C00 + i * 2)
        if v < 0x8000 then
          local p = rshift(i - 0x100, 4)
          out.objPal[p] = out.objPal[p] or {}
          out.objPal[p][band(i, 15)] = v
        end
      end
    end
    if cont and c > cont then
      local list = {}
      for slot = 0, fairySlot - 1 do
        local a = 0x03002780 + slot * 8
        local a0, a1, a2 = S.r16(a), S.r16(a + 2), S.r16(a + 4)
        if a0 ~= 0 or a1 ~= 0 or a2 ~= 0 then
          if band(a0, 0xC300) ~= 0 or band(a1, 0xC000) ~= 0 then return nil end   -- (only plain 8 x 8 OBJ expected)
          local tile = band(a2, 0x3FF)
          list[#list + 1] = { band(a1, 0x1FF), band(a0, 0xFF), tile, rshift(a2, 12), band(rshift(a1, 12), 1), band(rshift(a1, 13), 1) }
          if not out.tiles[tile] then
            local b = {}
            for k = 0, 31 do b[k + 1] = string.char(S.r8(0x06010000 + tile * 32 + k)) end
            out.tiles[tile] = table.concat(b)
          end
        end
      end
      out.letters[c - cont] = list
    end
    if st == 9 and not menu then
      menu = c
      out.msg = S.r16(B + 0x1AE8)
    end
    if menu and c >= menu + 2 then break end
  end
  if not (cont and menu) then return nil end   -- (gave up: no letters / menu within the cap)
  out.cont, out.menu = cont, menu
  for _, s in ipairs(snd) do
    if s[1] > cont and s[1] < menu then out.snd[#out.snd + 1] = s end
  end
  out.spin0 = nil
  for c = 0, menu do if out.pose[c] and not out.spin0 then out.spin0 = c end end
  return out
end

function M.extract(rom, R, check)
  if not (rom and rom.data) then return {} end
  local F = require("src.zelda.alttp.Fairy123")
  local imm8, lit, blTarget = F.imm8, F.lit, F.blTarget
  local S = M.SITES
  local t = {}
  local function u8(a) return rom:u8(a - 0x08000000) end
  local ok = lit(rom, S.modLit) == S.table and rom:u32(S.table - 0x08000000 + 7 * 4) == S.st7
    and rom:u32(S.table - 0x08000000 + 8 * 4) == S.st8 and rom:u32(S.table - 0x08000000 + 9 * 4) == S.st9
  t.menuMsg = imm8(rom, S.menuMsg, 0xFF00, MOVS0)
  t.window = lit(rom, S.windowLit)
  t.a02 = imm8(rom, S.a02init, 0xFF00, MOVS1)
  t.slot = imm8(rom, S.fairySlot, 0xFF00, MOVS0)
  t.fx = imm8(rom, S.fairyX, 0xFF00, MOVS0)
  local yLit, cLit = lit(rom, S.fairyYLit), lit(rom, S.fairyCharLit)
  t.ySub = imm8(rom, S.fairyYSub, 0xFF00, SUBS0)
  t.frameVar = lit(rom, S.frameLit)
  t.frameMask = imm8(rom, S.frameMask, 0xFF00, MOVS0)
  local fl = imm8(rom, S.fairyFlags, 0xFF00, MOVS1)
  t.size = imm8(rom, S.fairySize, 0xFF00, MOVS0)
  t.sel = imm8(rom, S.selMask, 0xFF00, MOVS3)
  t.heldVar, t.newVar = lit(rom, S.heldLit), lit(rom, S.newLit)
  t.heldMask = imm8(rom, S.heldMask, 0xFF00, MOVS0)
  t.rep = imm8(rom, S.rep, 0xFF00, MOVS1)
  t.moveSnd = imm8(rom, S.moveSnd, 0xFF00, MOVS0)
  t.okSnd = imm8(rom, S.okSnd, 0xFF00, MOVS0)
  local kA, kB, kS = imm8(rom, S.okA, 0xFF00, MOVS1), imm8(rom, S.okB, 0xFF00, MOVS0), imm8(rom, S.okStart, 0xFF00, MOVS0)
  local sm = imm8(rom, S.saveMsg, 0xFF00, MOVS0)
  t.saveUpTo = imm8(rom, S.saveCmp, 0xFF00, CMP0)
  t.wait = imm8(rom, S.wait, 0xFF00, CMP0)
  t.quit = imm8(rom, S.quitCmp, 0xFF00, CMP0)
  t.row = imm8(rom, S.oamRow, 0xFF00, MOVS5)
  t.face = imm8(rom, S.face, 0xFF00, MOVS0)
  ok = ok and lit(rom, S.lettersLit) and t.menuMsg and t.window and t.a02 and t.slot and t.fx and yLit and cLit and t.ySub
    and t.frameVar == 0x996 and t.frameMask and fl and t.size == 2 and t.sel and t.heldVar == 0x545 and t.newVar == 0x534
    and t.heldMask and t.rep and t.moveSnd and t.okSnd and kA and kB and kS and sm and t.saveUpTo and t.wait and t.quit
    and t.row and t.face and lit(rom, S.oamFlagLit) == 0x17FD and imm8(rom, S.oamFlagMask, 0xFF00, MOVS0) == 1
    and lit(rom, S.oamPoseLit) == 0x1793 and lit(rom, S.faceLit) == 0x16D5
    and blTarget(rom, S.save0) == S.saveFn and blTarget(rom, S.save1) == S.saveFn
    and rom:u16(S.saveMsg - 0x08000000 + 2) == 0x0040   -- lsls r0, r0, #1
  if ok then
    t.confirm = bor(kA, kB, kS)
    t.flags = rshift(lshift(fl, 7), 8)
    t.saveMsg = sm * 2
    t.fy, t.chars = {}, {}
    for i = 0, 2 do t.fy[i] = u8(yLit + i) - t.ySub end
    for i = 0, 1 do t.chars[i] = u8(cLit + i) end
    local run = M.run(rom.data, t.slot)
    ok = run ~= nil
    if ok then
      -- relations: the menu's message is the code's, the letters are 8 letters of two tiles each at their last frame,
      -- one sound between the letters' start and the menu, the spin's last pose held
      local last = run.letters[run.menu - run.cont]
      ok = run.msg == t.menuMsg and run.face == t.face and last and #last == 16 and #run.snd >= 1 and run.spin0 ~= nil
        and run.spin0 < run.cont and run.objPal ~= nil and run.objPal[4] ~= nil and run.objPal[6] ~= nil
      for k, v in pairs(run) do t[k] = v end
    end
  end
  if check then check(ok == true, "death149: module 0x12's letters / menu / spin (table entries, message / window / fairy / key / sound / wait / save immediates and literals, LinkOam's death row checked; run to the menu)") end
  if not ok then return {} end
  t.ok = true
  return t
end

local function T(game)
  local t = game and game.data and game.data.t and game.data.t[M.NAME]
  return t and t.ok and t
end
M.T = T

-- the game over's call index this frame (go.t = 1 on the module's first frame)
local function callOf(go) return (go.t or 1) - 1 end
M.callOf = callOf

-- Link's death pose for call c (nil before the spin)
function M.poseAt(t, c)
  if not t.spin0 or c < t.spin0 then return nil end
  local lastC = t.spin0
  for k = c, t.spin0, -1 do if t.pose[k] then return t.pose[k] end; lastC = k end
  return t.pose[lastC]
end

-- the letters for call c (from the state-7 frames; the last frame held)
function M.lettersAt(t, c)
  local k = c - t.cont
  if k < 1 then return nil end
  local n = t.menu + 2 - t.cont
  return t.letters[math.min(k, n)]
end

-- the menu's state step for one frame (keys: sel / up / down held / confirm); returns the sound to start or nil
function M.menuStep(t, m, keys)
  m.fairy = m.cur   -- 0x080B165C runs first: the cursor drawn where it was
  local s
  if keys.sel then
    m.cur = (m.cur + 1) % 3
    m.a02 = t.rep
    s = t.moveSnd
  else
    local v = m.a02 - 1
    m.a02 = v
    if v == 0 then
      m.a02 = v + 1
      if keys.down or keys.up then
        if keys.down then m.cur = (m.cur + 1) % 3 else m.cur = (m.cur + 2) % 3 end
        m.a02 = t.rep
        s = t.moveSnd
      end
    end
  end
  if keys.confirm then
    m.chosen = m.cur
    m.n = 1
    s = t.okSnd   -- (a move on the same frame is followed by the confirm's start)
  end
  return s
end

local function sfx(game, id)
  local okS, Sfx = pcall(require, "src.zelda.alttp.Sfx")
  if okS and Sfx.start and game.data.t and game.data.t.sfx then Sfx.start(game, id, "death149") end
  game.death149Snd = game.death149Snd or {}
  table.insert(game.death149Snd, { id, game.gameOver and game.gameOver.t or -1 })
end

-- run a message box's frame through the port's text code (its sounds / speeds)
local function boxFrame(game, box, n)
  local T143 = require("src.zelda.alttp.Text143")
  local prev = T143.cur
  T143.cur = game
  for _ = 1, n or 1 do
    local ok, err = pcall(box.update, box, false, false, false)
    if not ok then T143.cur = prev; error(err, 0) end
  end
  T143.cur = prev
end

local function printed(box) return box.done or box.waitKey or (box.i or 1) > #(box.toks or {}) end

-- the menu message in the cartridge's window (row / column from the window word, no border), printed at once
function M.openMenu(game, t)
  local Text = require("src.zelda.alttp.Text")
  local box = Text.open(game.data, Text.bmgIndex(t.menuMsg), { name = game.playerName })
  local w = band(t.window, 0x7FF) / 2
  local col, row = w % 32, math.floor(w / 32)
  local wx, wy = col * 8 - 8, row * 8
  box.window = function() return wx, wy end
  box.border = false
  box.death149 = true
  game.textBox = box
  local n = 0
  while not printed(box) and n < 60 do boxFrame(game, box); n = n + 1 end
  game.death149Prints = n
  return box
end

local function held(game, b) local i = game.input; return i and i.isDown and i.isDown(b) == true end
local function pressed(game, b) local i = game.input; return i and i.wasPressed and i.wasPressed(b) == true end

-- the end of the menu: save / quit / continue (the continue: the module's last frame, as before)
function M.finish(game, t, go, d, go0, ...)
  game.textBox = nil
  local S143 = require("src.zelda.alttp.Start143")
  d.done = true
  game.death149Choice = d.chosen
  if d.chosen <= t.saveUpTo then S143.save(game); game.death149Saved = (game.death149Saved or 0) + 1 end
  if d.chosen == t.quit then
    local okQ, Q = pcall(require, "src.zelda.alttp.Quit147")
    local rs = (okQ and Q.restart0) or S143.restart
    game.death149Quit = (game.death149Quit or 0) + 1
    if rs(game) then return end
    -- (no runtime to restart: a harness) the continue follows
  end
  local G = require("src.zelda.alttp.Game")
  go.t = (G.GAMEOVER_FRAMES or (t.cont + 1)) - 1
  return go0(game, ...)
end

-- letters / fairy drawing
local O = {}
M.O = O
-- a palette row: the field's sprite palette with the colours state 6 loaded over it
function M.palette(t, spr, p)
  local row = {}
  local base = spr and spr.pal and spr.pal[p] or {}
  local load = t.objPal and t.objPal[p] or {}
  for i = 0, 15 do row[i] = load[i] or base[i] or 0 end
  return row
end

-- one 8 x 8 4bpp tile (32 bytes) in a palette row -> Image (cached)
local function tileImage(src, pal, key)
  O.cache = O.cache or {}
  key = key .. ":" .. table.concat(pal, ",", 0, 15)
  local im = O.cache[key]
  if im then return im end
  if not src or #src < 32 then return nil end
  local img = love.image.newImageData(8, 8)
  for y = 0, 7 do
    for xb = 0, 3 do
      local b = src:byte(y * 4 + xb + 1) or 0
      for h = 0, 1 do
        local v = h == 0 and b % 16 or math.floor(b / 16)
        if v ~= 0 then
          local c = pal[v] or 0
          img:setPixel(xb * 2 + h, y, band(c, 31) / 31, band(rshift(c, 5), 31) / 31, band(rshift(c, 10), 31) / 31, 1)
        end
      end
    end
  end
  im = love.graphics.newImage(img)
  im:setFilter("nearest", "nearest")
  O.cache[key] = im
  return im
end

-- the fairy's 16 x 16 from the field's sprite sheets (Sprites:tileSource, 2-D OBJ rows of 32), palette 4 as loaded
local function fairy(spr, t, ch, x, y)
  local pal = M.palette(t, spr, band(rshift(t.flags, 1), 7))
  local hf, vf = band(t.flags, 0x40) ~= 0, band(t.flags, 0x80) ~= 0
  for ty = 0, 1 do
    for tx = 0, 1 do
      local tile = band(t.flags, 1) * 256 + ch + ty * 32 + tx
      local sheet, idx = spr:tileSource(tile)
      if sheet and spr.data and spr.data.spr then
        local off = sheet * 4096 + idx * 32
        local im = tileImage(spr.data.spr:sub(off + 1, off + 32), pal, "f" .. sheet .. ":" .. idx)
        if im then
          local dx = hf and (1 - tx) * 8 or tx * 8
          local dy = vf and (1 - ty) * 8 or ty * 8
          love.graphics.draw(im, x + dx + (hf and 8 or 0), y + dy + (vf and 8 or 0), 0, hf and -1 or 1, vf and -1 or 1)
        end
      end
    end
  end
end

function M.draw(game, t, d)
  local lg = love and love.graphics
  if not lg then return end
  local go = game.gameOver
  local c = callOf(go)
  local spr = game.shadowSprites and game:shadowSprites()
  local list = M.lettersAt(t, c)
  if list then
    lg.push("all")
    lg.setColor(1, 1, 1, 1)
    for i = #list, 1, -1 do
      local e = list[i]
      local im = tileImage(t.tiles[e[3]], M.palette(t, spr, e[4]), "l" .. e[3])
      if im then
        local x = e[1] >= 256 and e[1] - 512 or e[1]
        local y = e[2] >= 160 and e[2] - 256 or e[2]
        lg.draw(im, x + (e[5] == 1 and 8 or 0), y + (e[6] == 1 and 8 or 0), 0, e[5] == 1 and -1 or 1, e[6] == 1 and -1 or 1)
      end
    end
    lg.pop()
    game.death149Letters = (game.death149Letters or 0) + 1
  end
  if d.fairy and spr then
    local fr = game.frame or 0
    local ch = t.chars[rshift(band(fr, t.frameMask), 3)] or t.chars[0]
    lg.push("all")
    lg.setColor(1, 1, 1, 1)
    fairy(spr, t, ch, t.fx, t.fy[d.fairy] or t.fy[0])
    lg.pop()
    game.death149Fairy = (game.death149Fairy or 0) + 1
  end
end

function M.install(G)
  if G.death149Installed then return end
  G.death149Installed = true
  local go0 = G.updateGameOver
  if go0 then
    function G:updateGameOver(...)
      local t = not M.disabled and T(self)
      local go = self.gameOver
      if not (t and go and not go.revive105) then return go0(self, ...) end
      local c = (go.t or 0)   -- the call this frame runs
      -- Link's spin: facing down from its first frame
      if t.spin0 and c == t.spin0 then self.link.facing = t.face end
      if c < t.cont then return go0(self, ...) end
      local d = go.d149
      if not d then d = { cur = 0 }; go.d149 = d end
      if d.done then return go0(self, ...) end
      go.t = c + 1
      -- the letters' sounds
      for _, s in ipairs(t.snd) do if s[1] == c then sfx(self, s[2]) end end
      if c < t.menu then return end
      if c == t.menu then
        d.a02 = t.a02
        M.openMenu(self, t)
        return
      end
      if not d.chosen then
        d.fairy = nil
        local keys = { sel = pressed(self, "select"), up = held(self, "up"), down = held(self, "down"),
          confirm = pressed(self, "a") or pressed(self, "b") or pressed(self, "start") }
        local s = M.menuStep(t, d, keys)
        if s then sfx(self, s) end
        if d.chosen then
          if self.textBox and self.textBox.death149 then self.textBox = nil end
          if d.chosen > t.saveUpTo then return M.finish(self, t, go, d, go0, ...) end
        end
        return
      end
      -- the saving message: the box opens two frames after the choice, runs a frame at a time; the end after the wait
      d.fairy = nil
      d.n = d.n + 1
      if d.n == 2 then self:showMessage(require("src.zelda.alttp.Text").bmgIndex(t.saveMsg)) end
      if self.textBox and d.n > 2 then boxFrame(self, self.textBox) end
      if d.n > t.wait then return M.finish(self, t, go, d, go0, ...) end
    end
  end
  -- Link's pose during the spin (LinkOam's death row)
  local lp0 = G.linkPose
  if lp0 then
    function G:linkPose(...)
      local t = not M.disabled and T(self)
      local go = self.gameOver
      if t and go and not go.revive105 then
        local p = M.poseAt(t, callOf(go))
        if p then return t.row, p end
      end
      return lp0(self, ...)
    end
  end
  -- the letters and the fairy over the HUD / text (OBJ over the BG)
  local dg0 = G.drawGameOver
  function G:drawGameOver(...)
    local t = not M.disabled and T(self)
    local go = self.gameOver
    if t and go and not go.revive105 and go.d149 then M.draw(self, t, go.d149) end
    if dg0 then return dg0(self, ...) end
  end
end

return M
