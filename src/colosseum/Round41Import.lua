-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 41'S IMPORT PIECE (cacheVersion 41), asked for by the online agent.
-- Everything is read from the player's disc at import time into the player's
-- cache (offsets / names below are format constants, not disc data):
--   * the species rows' GENDER RATIO (common_rel, the 0x11C-byte species rows;
--     the byte after the catch rate: row +0x13 when the catch rate is +0x12,
--     i.e. 0x16 bytes BEFORE the name id ColosseumParty.findSpecies anchors
--     its rows on; checked: 0 all male, 254 all female, 255 genderless, else
--     the Gen 3 threshold) -> ColoMake's gender ask
--   * the trade scene's particle bank (pokemonchange_menu.fsys
--     `poke_exchange_gpt`, file type 0x14, a GPT1 bank at its start): its
--     particle part (Ps35's generator descriptors and programs) and its
--     textures (decoded as Wzx33Import / Ps35Import decode the bike's)
-- Written: colosseum_round41.lua = { version, gender = { { species, ratio }, ... },
--   trade = { file = <.gpt>, groups = { { w, h, fmt, frames = { <.crgb> } } } }, counts }
--   and colosseum_round41/trade_effect.gpt + trade_<g>_<i>.crgb.

local M = {}
M.PATH = "data/generated/colosseum_round41.lua"
M.DIR = "data/generated/colosseum_round41/"
M.VERSION = 1
M.GENDER_COL, M.INDEX_COL, M.MAX_SPECIES = -0x16, 0x16, 450 -- relative to the name id (findSpecies' row start)
M.TRADE = { ARCHIVE = "pokemonchange_menu", NAME = "poke_exchange_gpt", TYPE = 0x14 }

-- species index -> gender ratio from common_rel's species rows (pure): { { index, ratio } } for rows whose
-- own index column agrees
function M.gender(rel)
  local out = {}
  if type(rel) ~= "string" then return out end
  local okP, _, info = pcall(function() return require("src.colosseum.ColosseumParty").findSpecies(rel) end)
  if not (okP and info and info.first and info.stride) then return out end
  for i = 1, M.MAX_SPECIES do
    local row = info.first + (i - 1) * info.stride
    if row + info.stride > #rel then break end
    local a, b = rel:byte(row + M.INDEX_COL + 1, row + M.INDEX_COL + 2)
    if a and b and a * 256 + b == i and row + M.GENDER_COL >= 0 then out[#out + 1] = { i, rel:byte(row + M.GENDER_COL + 1) } end
  end
  return out
end

-- the run-time map { [species] = ratio }
function M.genderMap(doc)
  local out = {}
  for _, p in ipairs(type(doc) == "table" and doc.gender or {}) do
    if type(p) == "table" and type(p[1]) == "number" and type(p[2]) == "number" then out[p[1]] = p[2] end
  end
  return out
end

-- the Gen 3 gender of a personality value for a ratio: "m" / "f" / nil (genderless)
function M.genderOf(ratio, pid)
  if ratio == nil or ratio == 255 then return nil end
  if ratio == 254 then return "f" end
  if ratio == 0 then return "m" end
  return ((pid or 0) % 256) < ratio and "f" or "m"
end

local function archive(imp, name)
  local disc = imp.disc
  if not (disc and disc.files) then return nil end
  for _, f in ipairs(disc.files) do
    local p = f.path:lower()
    if p == (name .. ".fsys"):lower() or p:match("/" .. name:lower() .. "%.fsys$") then
      local raw = disc:readFile(f)
      if not raw then return nil end
      return require("src.colosseum.Fsys").parse(raw, f.path)
    end
  end
end

-- the trade bank: particle part + textures (nil when absent)
function M.trade(imp)
  local fs = archive(imp, M.TRADE.ARCHIVE)
  local e = fs and fs:find(M.TRADE.NAME, M.TRADE.TYPE)
  if not e then return nil end
  local ok, data = pcall(fs.read, fs, e)
  if not (ok and type(data) == "string") then return nil end
  local o = (data:find("GPT1", 1, true) or 0) - 1
  if o < 0 then return nil end
  local Ps = require("src.colosseum.Ps35Import")
  local part = Ps.particlePart(data, o)
  if not part then return nil end
  local file = M.DIR .. "trade_effect.gpt"
  imp:_write(file, part)
  local W = require("src.colosseum.Wzx33Import")
  local Gx = require("src.colosseum.GxTexture")
  local TexCodec = require("src.colosseum.TexCodec")
  local groups, frames = {}, 0
  for g, grp in ipairs(W.textureGroups(data, o) or {}) do
    local gg = { w = grp.w, h = grp.h, fmt = grp.fmt, frames = {} }
    for i, off in ipairs(grp.images) do
      local okd, rgba = pcall(Gx.decode, data, off, grp.w, grp.h, grp.fmt)
      if okd and type(rgba) == "string" then
        local f = ("%strade_%d_%d.crgb"):format(M.DIR, g, i)
        imp:_write(f, TexCodec.packRgba(rgba, grp.w, grp.h, true))
        gg.frames[#gg.frames + 1] = f
        frames = frames + 1
      end
    end
    groups[#groups + 1] = gg
  end
  return { file = file, bytes = #part, groups = groups }, frames
end

function M.build(imp)
  local doc = { version = M.VERSION, counts = { gender = 0, tradeBytes = 0, tradeFrames = 0 } }
  doc.gender = M.gender(imp.commonRel)
  doc.counts.gender = #doc.gender
  local ok, t, frames = pcall(M.trade, imp)
  if ok and t then
    doc.trade = t
    doc.counts.tradeBytes, doc.counts.tradeFrames = t.bytes, frames or 0
  elseif not ok and imp.log then
    imp.log[#imp.log + 1] = "round41 trade bank: " .. tostring(t)
  end
  return doc
end

function M.write(imp)
  local doc = M.build(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  if imp.stats then
    imp.stats.round41Gender = doc.counts.gender
    imp.stats.round41TradeBytes = doc.counts.tradeBytes
  end
  return doc
end

-- run time: the cache's doc (nil on an older cache)
function M.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, M.PATH)
  return ok and type(v) == "table" and v or nil
end

return M
