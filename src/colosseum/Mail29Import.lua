-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE E-MAILS' PICTURES AT IMPORT (round 29, cacheVersion 29). No love.* here.
--
-- A mail row's +0x18 word (Mail27Import) is an ARCHIVE ID: the picture viewer
-- (start.dol 0x8004E9C0, run when A is pressed on window 0x74 and
-- 0x801D16F0 returns the word) loads that archive through 0x8017B3E4 ->
-- 0x8017E09C, waits for it (0x8017B2CC), shows window 0x77, then releases
-- it (0x8017B1CC / 0x800F915C). On the USA disc the three attached archives
-- each hold one GS texture (type 0x12). The import keeps, for every archive
-- that is a single GS texture, its bytes by archive id, and decodes the ones
-- a mail row names into the UI texture folder (UiAssets' format).
-- Written: colosseum_mail29.lua = { pictures = { [archive id] = { file, w, h, name } }, count }

local M = {}
M.PATH = "data/generated/colosseum_mail29.lua"
M.DIR = "data/generated/colosseum_ui/"
M.TEX_TYPE = 0x12
M.MAX_BYTES = 0x200000 -- a single-texture archive larger than this is not a picture

-- every archive: a single GS texture is kept (by archive id); common's mail REL too
function M.collect(imp, fs, archive)
  if archive == "common" and not imp.mailRel29 then
    local M27 = require("src.colosseum.Mail27Import")
    local e = fs:find(M27.MAIL_REL, 0x1C)
    if e then local ok, s = pcall(fs.read, fs, e); if ok then imp.mailRel29 = s end end
  end
  local es = fs.entries or {}
  if #es ~= 1 or es[1].fileType ~= M.TEX_TYPE or not fs.archiveId then return end
  if (es[1].size or 0) > M.MAX_BYTES then return end
  local ok, s = pcall(fs.read, fs, es[1])
  if not ok or type(s) ~= "string" then return end
  imp.pics29 = imp.pics29 or {}
  imp.pics29[fs.archiveId] = { raw = s, name = es[1].name }
end

-- the mail rows' archive ids -> decoded pictures
function M.build(imp)
  local doc = { version = 1, pictures = {}, count = 0, missing = 0 }
  local M27 = require("src.colosseum.Mail27Import")
  local mails = imp.mailRel29 and M27.build(imp.mailRel29, nil).mails or {}
  local U = require("src.colosseum.UiAssets")
  local TexCodec = require("src.colosseum.TexCodec")
  local pics = imp.pics29 or {}
  for _, r in pairs(mails) do
    local id = r.attach
    if id and id ~= 0 and id ~= 0xFFFFFFFF and not doc.pictures[id] then
      local p = pics[id]
      local rgba, hd
      if p then rgba, hd = U.decode(p.raw) end
      if rgba then
        local file = ("%smail29_%x.crgb"):format(M.DIR, id)
        imp:_write(file, TexCodec.packRgba(rgba, hd.w, hd.h, true))
        doc.pictures[id] = { file = file, w = hd.w, h = hd.h, name = p.name }
        doc.count = doc.count + 1
      else
        doc.missing = doc.missing + 1
      end
    end
  end
  return doc
end

function M.write(imp)
  local doc = M.build(imp)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  imp.stats.pictures29 = doc.count
  imp.pics29, imp.mailRel29 = nil, nil
  return doc
end

return M
