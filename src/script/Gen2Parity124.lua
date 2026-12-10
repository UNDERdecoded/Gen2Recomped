-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- GEN 2 SCRIPTS, ROUND 124.
--
--   givemoney (and every Commands.give_money)  stops at the ROM's MaxMoney
--     (src/core/Gen2Money124.lua)
--   PRISM'S NAME-TO-TEXT COMMANDS   pokenamemem, itemtotext, mapnametotext,
--     landmarktotext, trainertotext / name / trainerclassname, readmoney,
--     stringtotext all end in ConvertMemToText, which copies the name into
--     wStringBuffer3 + n (n below 3, else 0) -- and leaves it in the buffer it
--     was built in (wStringBuffer1, stringtotext's wStringBuffer2).  The port
--     counted every Prism buffer operand from wStringBuffer1 (that IS the rule
--     for getnthstring / copystring / itemplural, GetNthStringBuffer), so a
--     line splicing {RAM:wStringBuffer3} printed a stale name.  The Magnet
--     Train's arrival -- `mapnametotext 0 / getnthstring regions, 0 /
--     jumptext "Welcome to <SB3>, <SB1>!"` -- is where it showed: the region
--     overwrote the city in the one slot both went to.  The rule comes from
--     field.gen2RomTables.prismBuf124 (src/import/Gen2Parity124.lua).
-- Nothing here holds cartridge data.
local Commands = require("src.script.Commands")

local M = {}

-- the port's handler -> the Script_* routine it stands for (the port's own
-- names; which buffers each routine writes is read off the ROM)
M.HANDLERS = {
  g2_getitemname = "Script_itemtotext", g2_getitemname_var = "Script_itemtotext",
  g2_getmonname = "Script_pokenamemem", g2_getmonname_var = "Script_pokenamemem",
  g2_buffer_landmark = "Script_mapnametotext", g2_buffer_landmark_name = "Script_landmarktotext",
  g2_buffer_trainer_name = "Script_trainertotext", g2_buffer_money = "Script_readmoney",
  g2_getstring = "Script_stringtotext",
}

function M.rule(game)
  if require("src.core.GameVersion").get() ~= "prism" then return nil end
  local R = require("src.import.Gen2RomTables").get(game, "prismBuf124")
  if type(R) ~= "table" or not R.dest or type(R.sources) ~= "table" then return nil end
  return R
end

-- where ConvertMemToText puts a name the port wrote to `slot` (= operand + 1)
function M.slots(R, label, slot)
  local op = (tonumber(slot) or 1) - 1
  if op < 0 or op >= (tonumber(R.cap) or 3) then op = 0 end
  return R.dest + op, R.sources[label]
end

local depth = 0
function M.wrap(name, label)
  local raw = Commands[name]
  if type(raw) ~= "function" then return false end
  Commands[name] = function(ctx, ...)
    local game = ctx and ctx.game
    local R = depth == 0 and game and M.rule(game) or nil
    if not R then return raw(ctx, ...) end
    -- run the port's handler on a scratch table, then write what the ROM writes
    local G2 = require("src.script.Gen2Commands")
    local real, legacy = game.stringBuffers, game.stringBuffer
    local writes = {}
    game.stringBuffers = setmetatable({}, {
      __index = real,
      __newindex = function(_, k, v) writes[#writes + 1] = { k, v } end,
    })
    depth = depth + 1
    local ok, r = pcall(raw, ctx, ...)
    depth = depth - 1
    game.stringBuffers, game.stringBuffer = real, legacy
    if not ok then error(r, 0) end
    for _, w in ipairs(writes) do
      local dest, src = M.slots(R, label, w[1])
      G2.setStringBuffer(game, dest, w[2])
      if src then G2.setStringBuffer(game, src, w[2]) end
    end
    return r
  end
  return true
end

local installed = false
function M.install()
  if installed then return end
  local ok = pcall(require, "src.script.Gen2Commands")
  if not ok then return end
  installed = true
  require("src.core.Gen2Money124").install()
  for name, label in pairs(M.HANDLERS) do M.wrap(name, label) end
end

return M
