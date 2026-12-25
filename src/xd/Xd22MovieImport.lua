-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 22 (XD-STORY): THE MOVIES AND THE ROOMS' TV TABLES (XdImport `-- xd20` line).
--   * A movie is a `movie_<name>.fsys` archive (GSfsys.toc names it by its archive id, the id
--     the scripts pass: 38.50 (0x08ED ..)) holding two uncompressed entries: type 0x2C = the
--     THP header (0x50 bytes on the TV movies: "THP\0", +0x10 f32 fps, +0x14 frames, +0x18 the
--     first frame's size, +0x20 the components' offset, +0x28 the first frame's offset - 0, the
--     data entry's start), type 0x2E = the frames (Nintendo THP: next / previous size, one size
--     per component, a JPEG whose scan is not byte-stuffed, DSP-ADPCM audio when present). The
--     TV movies are 192 x 144 video only at 29.97 fps (tv_news_ren 450 frames).
--     Imported: header .. frames in 4 MiB parts (front/ThpMovie reads them), `dataAt` = the
--     header's length (the frame offsets count from the data entry).
--   * A room's TV TABLE = the floor row's +0x28 record (common_rel's floor table; the room REL's
--     prolog fills it as it fills the characters' record): 0x14-byte rows read by 0x801257F4 /
--     0x801259DC: +0x00 kind (1 = a movie on a render target), +0x01 loop, +0x02 u16 the id 38.34
--     picks, +0x04 / +0x06 u16 the render target's width / height (0x80102404), +0x08 u32 the TV
--     model's id, +0x0C u32 the movie's archive id (0x801E3D8C), +0x10 u32 the screen model.
--     M6_junk_1F's rows 0..6 = tv_news_common, tv_news_ren, tv_music_chiril, tv_deathgold_appear,
--     tv_agent_report, tv_cyobin_comments, tv_battle_demo (192 x 144).
-- -> data/generated/xd_movie22.lua { movies = { [archive id] = rec }, tv = { [floor id] = rows } }
--    + data/generated/xd_movie22/<name>.<nnn>
-- No game data here.

local X = {}
X.PATH = "data/generated/xd_movie22.lua"
X.DIR = "data/generated/xd_movie22/"
X.PART = 4 * 1024 * 1024
X.TV_ROW = 0x14
X.TV_FIELD = 0x28 -- the floor row's word that names the TV record
-- the story's movies (the title's own are XD-MENUS' front end)
X.MOVIES = { "^movie_tv_", "^movie_relive_complete$", "^movie_ending$", "^movie_staffroll$", "^movie_gs_logo$", "^movie_tpc_logo$" } -- xd30c (cache 30): + the boot logo movies (XD-OPENING's boot sequence)

local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return a * 256 + b end
local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); if not d then return nil end; return ((a * 256 + b) * 256 + c) * 256 + d end

function X.wanted(name)
  for _, p in ipairs(X.MOVIES) do if name:match(p) then return true end end
  return false
end

-- (pure) a TV row at offset o
function X.tvRow(s, o)
  if type(s) ~= "string" or o + X.TV_ROW > #s then return nil end
  return { kind = s:byte(o + 1), loop = s:byte(o + 2), id = u16(s, o + 2), w = u16(s, o + 4), h = u16(s, o + 6),
    model = u32(s, o + 8), movie = u32(s, o + 0x0C), screen = u32(s, o + 0x10) }
end

-- (pure) the TV rows of every floor: floorPtrs = { [rid] = the +0x28 record address }, rels = { [archive] = roomRel }
function X.tvTables(floorPtrs, rels)
  local F = require("src.xd.XdFloors")
  local out, n = {}, 0
  for rid, rec in pairs(floorPtrs) do
    for _, rr in pairs(rels or {}) do
      local off, cnt = F.record(rr, rec)
      if off and cnt and cnt > 0 and cnt < 64 then
        local rows = {}
        for i = 0, cnt - 1 do rows[#rows + 1] = X.tvRow(rr.raw, off + i * X.TV_ROW) end
        out[rid] = rows; n = n + 1
        break
      end
    end
  end
  return out, n
end

-- the floor rows' +0x28 record addresses (common_rel's relocations)
function X.floorTvPtrs(commonRel)
  local Rel = require("src.colosseum.RelModule")
  local F = require("src.xd.XdFloors")
  local m = Rel.parse(commonRel)
  if not m then return {} end
  local off, n = Rel.table(m, Rel.prologTables(m), F.FLOOR_SLOT)
  if not off then return {} end
  local ptr = {}
  for _, r in ipairs(m.relocs) do
    if r.module == 0 and r.type == Rel.ADDR32 then
      local sec = m.sections[r.sec]
      if sec and sec.off > 0 then ptr[sec.off + r.off] = r.addend end
    end
  end
  local out = {}
  for i = 0, n - 1 do
    local o = off + i * F.ROW
    local p = ptr[o + X.TV_FIELD]
    if p then out[u16(commonRel, o + 2)] = p end
  end
  return out
end

-- (pure) a movie archive's header part (the bytes up to its first data) -> header entry, data entry
function X.entries(head)
  local Fsys = require("src.colosseum.Fsys")
  local fs = Fsys.parse(head, "movie")
  if not fs then return nil end
  local h, d
  for _, e in ipairs(fs.entries) do
    if e.fileType == 0x2C and not e.compressed then h = e elseif e.fileType == 0x2E and not e.compressed then d = e end
  end
  return h, d, fs.archiveId
end

function X.movies(imp, doc)
  local disc = imp.disc
  if not (disc and disc.files and disc.img) then return 0 end
  local n = 0
  for _, f in ipairs(disc.files) do
    local base = (f.path:match("([^/]+)%.fsys$") or ""):lower()
    if X.wanted(base) and f.size and f.size > 0x60 then
      local top = disc.img:read(f.offset, math.min(f.size, 0x1000))
      local first = top and u32(top, 0x48)
      if first and first > 0 and first <= f.size then
        local head = first <= #top and top:sub(1, first) or disc.img:read(f.offset, first)
        local he, de, aid = X.entries(head)
        if he and de then
          local hdr = disc.img:read(f.offset + he.offset, he.size)
          local name = base:gsub("^movie_", "")
          local total, parts = #hdr + de.size, 0
          local buf = hdr
          local pos = 0
          while pos < de.size do
            local want = X.PART - #buf
            local take = math.min(want, de.size - pos)
            local chunk = disc.img:read(f.offset + de.offset + pos, take)
            if not chunk or #chunk ~= take then break end
            buf = buf .. chunk; pos = pos + take
            if #buf >= X.PART or pos >= de.size then
              imp:_write(("%s%s.%03d"):format(X.DIR, name, parts), buf)
              parts = parts + 1; buf = ""
            end
          end
          doc.movies[aid] = { name = name, size = total, parts = parts, part = X.PART, dir = X.DIR, dataAt = #hdr }
          n = n + 1
        end
      end
    end
  end
  return n
end

function X.finish(imp, commonRel)
  local doc = { movies = {}, tv = {} }
  pcall(function() doc.tv = X.tvTables(X.floorTvPtrs(commonRel), imp.xdRels or imp.xdRels22) end) -- xd20 (r24 story): imp.xdRels is already cleared here (XdImport keeps xdRels22)
  local okM, e = pcall(X.movies, imp, doc)
  if not okM then imp.log[#imp.log + 1] = "xd22 movies: " .. tostring(e) end
  imp:_write(X.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(doc) .. "\n")
  return doc
end

function X.load(cache)
  if not cache then return nil end
  local ok, v = pcall(cache.loadLua, cache, X.PATH)
  return ok and type(v) == "table" and v or nil
end

return X
