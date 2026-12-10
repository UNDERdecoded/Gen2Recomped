-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2, ROUND 146, read off the player's ROM (field.gen2RomTables).
--
-- saveAsk146 (all five)
--   What START -> SAVE does after the save box is up (SaveMenu):
--   * `question`: the text SaveMenu loads into hl before it asks
--     (WouldYouLikeToSaveTheGameText -- Prism keeps it unnamed);
--   * `yesNo`: where the YES/NO box sits.  Gold / Silver / Crystal / Prism ask
--     through SaveTheGame_yesorno, which hands PlaceYesNoBox its own
--     `ld bc, <column><row>`; Polished calls YesNoBox, whose position routine
--     loads the usual one.  Width / height are the two `add a, n` the box
--     routine adds to the left / top coordinate (+1: both edges are cells);
--   * `steps`: what follows a YES, in order -- `text` (a PrintText line:
--     "SAVING... DON'T TURN OFF THE POWER." / "<PLAYER> saved the game."),
--     `delay` (DelayFrames' count), `save` (the write) and `sfx` (the
--     WaitPlaySFX sound id) -- walked through SaveMenu and the save routines
--     it calls.  Prism and Polished save first and print one line; Gold,
--     Silver and Crystal print the warning, wait, save, wait and print the
--     second line.
-- Nothing here holds cartridge data.  The opcode values are the SM83
-- instruction set; the routine names are pret's.
local H = require("src.import.Gen2Parity133")._h
local byte, word, sym = H.byte, H.word, H.sym

local M = {}

local function charmap(x)
  local m = x.manifest and x.manifest.charmap
  if type(m) == "table" and next(m) then return m end
  local ok, c = pcall(x.readSourceTable, x, "charmap")
  return ok and c or nil
end

-- a PrintText text, decoded (Polished: its own text format as a fallback)
local function text(x, bank, a)
  if not (bank and a) then return nil end
  local okP, prism = pcall(x.layout, x, "prismCharmap", 0)
  if okP and prism and prism ~= 0 and x.gen2PrismDecodeTextAt then
    local okD, s = pcall(x.gen2PrismDecodeTextAt, x, bank, a, charmap(x))
    if okD and type(s) == "string" and s:gsub("%s+$", "") ~= "" then return (s:gsub("%s+$", "")) end
  end
  local ok, v = pcall(x.decodeGen2TextAt, x, bank, a, charmap(x))
  if ok and type(v) == "string" and v ~= "" then return (v:gsub("%s+$", "")) end
  local okT, chars = pcall(x.gen2PolishedText, x, bank, a, 0)
  if okT and type(chars) == "table" then
    local okG, s = pcall(x.gen2GlyphBytes, x, chars, charmap(x))
    if okG and type(s) == "string" and s ~= "" then return (s:gsub("%s+$", "")) end
  end
  return nil
end
M._text = text

local function addrOf(x, ...)
  local s = sym(x, ...)
  return s and s.address or nil
end

-- the two `add a, n` of the YES/NO box routine (width, height)
local function boxSize(x)
  for _, n in ipairs({ "_YesNoBox", "HandleYesNoMenu", "PlaceYesNoBox" }) do
    local s = sym(x, n)
    if s then
      local adds = {}
      for p = s.address, s.address + 40 do
        local op = byte(x, s.bank, p)
        if op == 0xC9 then break end
        if op == 0xC6 then adds[#adds + 1] = byte(x, s.bank, p + 1) end
        if #adds == 2 then return adds[1] + 1, adds[2] + 1 end
      end
    end
  end
  return nil
end

-- the first `ld bc, nn` in the first bytes of a routine (following the
-- calls it starts with, one level: Polished's YesNoBox)
local function firstBC(x, bank, a, depth)
  local p = a
  for _ = 1, 8 do
    local op = byte(x, bank, p)
    if not op then break end
    if op == 0x01 then return byte(x, bank, p + 2), byte(x, bank, p + 1) end
    if op == 0xCD and (depth or 0) < 1 then
      local t = word(x, bank, p + 1)
      if t then
        local bx, by = firstBC(x, bank, t, (depth or 0) + 1)
        if bx then return bx, by end
      end
    end
    if op == 0xC9 or op == 0x18 or op == 0xC3 then break end
    p = p + H.len(x, op)
  end
  return nil
end

local SAVE_ROUTINES = { SavingDontTurnOffThePower = true, _SavingDontTurnOffThePower = true,
  SavedTheGame = true, SaveTheGame = true, PrintSavedGameText = true }

local function saveAsk(x)
  local sm = sym(x, "SaveMenu")
  if not sm then return nil end
  local bank = sm.bank
  local out = { steps = {} }
  local pyn = addrOf(x, "PlaceYesNoBox")
  local ynb = addrOf(x, "YesNoBox")
  local yesOrNo = addrOf(x, "SaveTheGame_yesorno")
  local printText = addrOf(x, "PrintText")
  local delayFrames = addrOf(x, "DelayFrames")
  local waitPlay = addrOf(x, "WaitPlaySFX")
  -- SaveMenu: the question, then where the YES/NO sits
  local ops = H.decode(x, bank, sm.address, 48)
  for i, o in ipairs(ops) do
    if o.op == 0x21 and o.w and not out.question then
      local nx = ops[i + 1]
      if nx and (nx.op == 0xCD or nx.op == 0x06) then
        out.question = text(x, bank, o.w)
        out.questionAt = o.w
      end
    end
    if o.op == 0xCD and yesOrNo and o.w == yesOrNo and pyn then
      for p = yesOrNo, yesOrNo + 24 do
        if byte(x, bank, p) == 0x01 and byte(x, bank, p + 3) == 0xCD and word(x, bank, p + 4) == pyn then
          out.yesNo = { x = byte(x, bank, p + 2), y = byte(x, bank, p + 1) }
          break
        end
        if byte(x, bank, p) == 0xC9 then break end
      end
    elseif o.op == 0xCD and ynb and o.w == ynb and not out.yesNo then
      local bx, by = firstBC(x, bank, ynb, 0)
      if bx then out.yesNo = { x = bx, y = by } end
    end
  end
  if out.yesNo then
    local w, h = boxSize(x)
    out.yesNo.w, out.yesNo.h = w or 6, h or 5
  end
  -- what a YES runs: SaveMenu's calls after the question, into the save
  -- routines (one level), in order
  local seen = {}
  local function walk(a, depth, cap)
    if seen[a] then return end
    seen[a] = true
    local list = H.decode(x, bank, a, cap or 40)
    for i, o in ipairs(list) do
      if (o.op == 0xCD or o.op == 0xC3) and o.w then
        local prev = list[i - 1]
        local name = o.w >= 0x4000 and H.labelOf(x, bank, o.w) or H.labelOf(x, 0, o.w)
        if printText and o.w == printText and prev and prev.op == 0x21 and prev.w then
          out.steps[#out.steps + 1] = { kind = "text", text = text(x, bank, prev.w), at = prev.w }
        elseif delayFrames and o.w == delayFrames and prev and prev.op == 0x0E then
          out.steps[#out.steps + 1] = { kind = "delay", frames = prev.b1 }
        elseif waitPlay and o.w == waitPlay and prev and prev.op == 0x11 and prev.w then
          out.steps[#out.steps + 1] = { kind = "sfx", id = prev.w }
        elseif name and name:find("SaveGameData$") then
          out.steps[#out.steps + 1] = { kind = "save" }
        elseif name and SAVE_ROUTINES[name] and depth < 2 and o.w >= 0x4000 then
          walk(o.w, depth + 1, 48)
        end
      end
    end
  end
  -- start after the question (past SaveTheGame_yesorno / the YES/NO call)
  local startAt
  for _, o in ipairs(ops) do
    if o.op == 0xCD and (o.w == yesOrNo or o.w == ynb) then startAt = o.pc + 3 end
  end
  if startAt then walk(startAt, 0, 24) end
  if not (out.question and out.yesNo) then return nil end
  local hasSave, hasText = false, false
  for _, s in ipairs(out.steps) do
    if s.kind == "save" then hasSave = true end
    if s.kind == "text" and s.text then hasText = true end
  end
  if not (hasSave and hasText) then out.steps = nil end
  return out
end
M._saveAsk = saveAsk

function M.register(T)
  T.readers.saveAsk146 = saveAsk
end

return M
