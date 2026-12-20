-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 17: THE POKeMON MODELS' OWN PARTICLES (import side; no love.*).
-- An XD .pkx keeps its GPT1 particle block between the header (0xE60) and the DAT (XdFormats.pkxHead:
-- +0x08 the block's size, the DAT at 0xE60 + the block 32-aligned); Colosseum's keeps it after the DAT
-- (+0x04, header 0x40). The block and the DAT's PTCL tracks are the same formats, so the XD file is
-- re-laid in Colosseum's order and handed to Ptcl12Import (colosseum_ptcl12.lua + its banks; the
-- run time, battle/fx/Ptcl12, draws them unchanged).

local M = {}
M.stats = { models = 0 }

local function be32(v) return string.char(math.floor(v / 0x1000000) % 256, math.floor(v / 0x10000) % 256, math.floor(v / 0x100) % 256, v % 256) end

-- XD .pkx bytes -> Colosseum's layout (header 0x40: +0 DAT size, +4 bank size; DAT; bank 32-aligned), or nil
function M.asColosseum(s)
  local XF = require("src.xd.XdFormats")
  local h = XF.pkxHead(s)
  if not (h and h.gptAt and h.gpt > 0x20) then return nil end
  local dat = s:sub(h.at + 1, h.at + h.dat)
  local bank = s:sub(h.gptAt + 1, h.gptAt + h.gpt)
  if bank:sub(1, 4) ~= "GPT1" then return nil end
  local pad = (math.floor((h.dat + 0x1F) / 0x20) * 0x20) - h.dat
  return be32(h.dat) .. be32(h.gpt) .. string.rep("\0", 0x38) .. dat .. string.rep("\0", pad) .. bank
end

function M.collect(imp, fs, e, s, archive)
  local c = s and M.asColosseum(s)
  if not c then return end
  local fake = { entries = { { fileType = 0x1E, name = archive:sub(5) } }, read = function() return c end }
  require("src.colosseum.battle.fx.Ptcl12Import").collect(imp, fake, archive)
  M.stats.models = M.stats.models + 1
end

function M.write(imp)
  return require("src.colosseum.battle.fx.Ptcl12Import").write(imp)
end

return M
