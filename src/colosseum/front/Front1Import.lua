-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE FRONT END'S IMPORT PIECE (front round 1; needs a cacheVersion bump - the
-- STORY agent owns the number). Everything is read from the player's disc at
-- import time into the player's cache; the addresses / names below are format
-- constants (where the game keeps them), not disc data:
--   * the front end's pictures (GS textures, type 0x12): the title's "vs"
--     pictures t_vs_* and its atlases (title.fsys), the top menu's pieces that
--     live in other menu archives (menu_045 / 055 / 070 colosseumbattle_menu,
--     menu_052 carde_menu), the boot logos (logo_nintendo, logo_gs)
--   * the title's 3D logo scene `logo_demo` (title.fsys, type 0x02: model set +
--     clips; its cameras cam_logo_demo_start / _stop are EventCamera's already)
--     and the top menu's background `menu_bg00` (topmenu.fsys, type 0x04), built
--     like the P*DA gadget (MenuGadget.build: skinned .cmdl + .canm)
--   * start.dol tables: the movies' sound cues (frame, sound, sound; 0x802E50E0
--     33 rows for autodemo01, 0x802E51A8 5 rows for openingdemo), the top
--     menu's help line per choice (0x802E4ED8, six u32), the title clip frames
--     that play sound 0x46E (sdata2 r2 - 0x7E98, two floats)
--   * the movies (movie/*.thp): tpc, gs_logo, autodemo01, openingdemo, copied
--     as 4 MiB parts (never one big string) for front/ThpMovie
-- Written: data/generated/colosseum_front1.lua + data/generated/colosseum_front1/.

local M = {}
M.PATH = "data/generated/colosseum_front1.lua"
M.DIR = "data/generated/colosseum_front1/"
M.VERSION = 11 -- front round 10: the Battle Mode VS card (window 0xBA): toolbattle_menu's pictures + its menu_bg01 scene, the chara_big trainer pictures, front/Vs10Import's tables; round 9: Battle Mode element animations, Check rules labels + rule bytes, coupons, mart flows (front/BattleMode9Import); round 7: the sprite rows' animations + cursor offsets + Battle Mode's bar element animations (front/WinAnim7Import v2; v8 had no cursor offsets); round 6: Battle Mode's rules / items / check messages / BATTLE NOW music + the species rows' height / weight / colour (front/BattleMode6Import); round 5: every picture of colosseumbattle_menu (the BATTLE MODE pages, front/BattleMode5); round 4: the battle sequences' generator scale by size class (0x801D9950); round 3: the window system's three DOL textures (0x80103CD8: 0x031A / 0x0622 / 0x06F7) + their sprite rows; round 2b: the PC icons (poke_body + species +0x110 / +0x118, Unown 0x802676F0); front round 2: the scenes' material animation + TEV colours (.cman / .ctev), sprites0 by the next row's word
M.PART = 4 * 1024 * 1024
M.ARCHIVES = { title = true, topmenu = true, colosseumbattle_menu = true, carde_menu = true,
  nintendo_logo = true, genius_logo = true, poke_body = true, -- round 2: poke_body = the PC's POKeMON icons
  toolbattle_menu = true, chara_big = true } -- round 10: the VS card (scene 0x397) and its trainer pictures
M.TEX = { menu_042 = true, menu_045 = true, menu_052 = true, menu_055 = true, menu_070 = true,
  menu_016 = true, menu_018 = true, logo_nintendo = true, logo_gs = true }
M.TEX_PREFIX = "^t_vs_"
M.WHOLE = { colosseumbattle_menu = true, -- round 5: BATTLE MODE's pages (scene 0x395) draw from every picture of their archive
  toolbattle_menu = true, chara_big = true } -- round 10: the VS card's pictures (menu_050 / menu_071 / menu_047) + the trainer pictures
M.MODELS = { { archive = "title", name = "logo_demo", type = 0x02 }, { archive = "topmenu", name = "menu_bg00", type = 0x04 },
  { archive = "toolbattle_menu", name = "menu_bg01", type = 0x04 } } -- round 10: the VS card's 3D background (cam_menu_bg01)
M.MOVIES = { "tpc", "gs_logo", "autodemo01", "openingdemo" }
-- start.dol: where the game keeps them (USA)
M.DOL = { cuesAuto = { at = 0x802E50E0, rows = 33 }, cuesOpening = { at = 0x802E51A8, rows = 5 },
  help = { at = 0x802E4ED8, n = 6 }, titleSfxFrames = { at = 0x804836A0 - 0x7E98, n = 2 },
  -- the sprite table (24-byte rows by ROW number, FORMATS "Sprites"): rows whose texture word is 0 (a picture
  -- on the window's own atlas: UiSprites keeps only named textures) - e.g. row 10, the Shadow face frame
  sprites = { at = 0x802E7DE8 - 11 * 24, rows = 1100 },
  -- the balls' 0x30-byte rows (0x80143DA0's table, by ball index; FORMATS "Battle sequences by event"):
  -- +0x04 in (recall), +0x08 open, +0x0C out, +0x10 down-in, +0x14 throw, +0x18 snag attack, +0x1C ball land,
  -- +0x20 miss, +0x24 poke out, +0x28 shake, +0x2C snatched - kind-4 numbers into the event table
  -- (0x803727C8, 0x0C-byte rows: +0x00 the wzx archive id)
  balls = { at = 0x80367AF0, rows = 13, events = 0x803727C8 },
  -- round 2: the bag's pocket table (pocket_menu, 0x4C-byte rows): +0x00 RGB, +0x20 the pocket's title message,
  -- +0x24 / +0x28 the field's action list + count, +0x2C / +0x30 the BATTLE's (0x80017CB8 takes row + 0x24 + mode * 8,
  -- mode r13 - 0x6540 = 1 when the battle opens the bag through 0x80018F88); entries 12 bytes: +0 message, +4 the
  -- action's code, +8 flags
  pockets = { at = 0x80266918, rows = 6, stride = 0x4C },
  -- round 2b: the PC's icons (0x80057F94): species field 0x5A = the species row's u32 at +0x110 (+0x118 shiny,
  -- 0x8011E264), a resource (file id << 16) in poke_body (archive 0x48A); Unown (species 0xC9) by letter from
  -- this table (28 rows: normal, shiny)
  unownBody = { at = 0x802676F0, rows = 28 },
  -- round 4: a battle sequence's particle generator scale by the POKeMON's size class (0x801D9950, called by the
  -- type-3 start 0x801D8B38 with the handler's class +0x10; floats in .sdata2 at r2 - 0x5358 .. - 0x5340): class
  -- -2, -1, 0 (and any other), 1, 2, 3. (Its move-id overrides - the seq run's +0x2C - do not apply to a viewer.)
  genScale = { [-2] = 0x804836A0 - 0x5358, [-1] = 0x804836A0 - 0x534C, [0] = 0x804836A0 - 0x5354,
    [1] = 0x804836A0 - 0x5348, [2] = 0x804836A0 - 0x5344, [3] = 0x804836A0 - 0x5340 } }
M.BODY = { NORMAL = 0x110, SHINY = 0x118, NAME_AT = 0x18, UNOWN = 0xC9 }

-- round 2b: species index -> { normal file id, shiny file id } of its PC icon (common_rel's species rows)
function M.speciesBody(rel)
  if type(rel) ~= "string" then return nil end
  local P = require("src.colosseum.ColosseumParty")
  local _, info = P.findSpecies(rel)
  if not info then return nil end
  local out = {}
  local function u32(str, o) local x, y, z, w = str:byte(o + 1, o + 4); return ((x * 256 + y) * 256 + z) * 256 + w end
  for idx = 1, P.MAX_SPECIES do
    local row = info.first + (idx - 1) * info.stride - M.BODY.NAME_AT
    if row < 0 or row + M.BODY.SHINY + 4 > #rel then break end
    local a, b = u32(rel, row + M.BODY.NORMAL), u32(rel, row + M.BODY.SHINY)
    if a > 0 or b > 0 then out[idx] = { math.floor(a / 65536), math.floor(b / 65536) } end
  end
  return out
end
M.BALL_FIELDS = { "recall", "open", "out", "downin", "throw", "attack", "land", "miss", "pokeOut", "shake", "snatched" }

-- ---- DOL reading (pure) ----------------------------------------------------------------------
local function u32(s, o) local a, b, c, d = s:byte(o + 1, o + 4); return ((a * 256 + b) * 256 + c) * 256 + d end
local function u16(s, o) local a, b = s:byte(o + 1, o + 2); return a * 256 + b end
local function f32(s, o)
  local v = u32(s, o)
  local sign = v >= 0x80000000 and -1 or 1
  local e = math.floor(v / 0x800000) % 256
  local m = v % 0x800000
  if e == 0 then return 0 end
  return sign * (1 + m / 0x800000) * 2 ^ (e - 127)
end
M.f32 = f32

-- address -> file offset in a DOL string (nil when outside every section)
function M.dolOffset(dol, addr)
  for i = 0, 17 do
    local off, at, sz = u32(dol, i * 4), u32(dol, 0x48 + i * 4), u32(dol, 0x90 + i * 4)
    if sz > 0 and addr >= at and addr < at + sz then return off + addr - at end
  end
  return nil
end

-- front round 3: the window system's set-up (0x80103CD8, from 0x80005990) makes three menu textures out of
-- GS-texture blobs in the DOL's data (0x800EFD3C) and registers them as file ids 0x031A / 0x0622 / 0x06F7 of
-- type 0x12 (0x800F9378) - no archive holds them: 0x031A is the YES / NO window's frame (sprites 183-189)
M.DOL_TEX = { { id = 0x031A, at = 0x803156E0 }, { id = 0x0622, at = 0x803254E0 }, { id = 0x06F7, at = 0x803357E0 } }
function M.dolTextures(dol)
  local out, rows = {}, {}
  if type(dol) ~= "string" then return out, rows end
  local U = require("src.colosseum.UiAssets")
  local want = {}
  for _, t in ipairs(M.DOL_TEX) do
    local o = M.dolOffset(dol, t.at)
    local hd = o and U.header(dol:sub(o + 1, o + 0x80 + 2048 * 1024))
    if o and hd then
      local size = hd.offset + require("src.colosseum.GxTexture").size(hd.w, hd.h, hd.gx)
      local rgba, h2 = U.decode(dol:sub(o + 1, o + size))
      if rgba then out[t.id] = { rgba = rgba, w = h2.w, h = h2.h }; want[t.id] = true end
    end
  end
  -- their sprite rows (the texture word after the rectangle: file id << 16 | 0x12 << 8), by sprite id
  local so = M.dolOffset(dol, M.DOL.sprites.at)
  if so then
    for r = 0, M.DOL.sprites.rows - 1 do
      local p = so + r * 24
      if p + 28 > #dol then break end
      local word = u32(dol, p + 24)
      local file = math.floor(word / 65536)
      if want[file] and math.floor(word / 256) % 256 == 0x12 then
        local x, y, w, h = u16(dol, p + 0x10), u16(dol, p + 0x12), u16(dol, p + 0x14), u16(dol, p + 0x16)
        -- keyed by the row's sprite id (+0x04: the windows' elements name sprites by id, not by row)
        if w > 0 and h > 0 then rows[u16(dol, p + 4)] = { file = file, x = x, y = y, w = w, h = h, a = dol:byte(p + 0x0F + 1), f = dol:byte(p + 9), row = r } end
      end
    end
  end
  return out, rows
end

function M.readDol(dol)
  local out = { cues = {}, help = {}, titleSfxFrames = {}, sprites0 = {} }
  if type(dol) ~= "string" or #dol < 0x100 then return out end
  for name, t in pairs({ autodemo01 = M.DOL.cuesAuto, openingdemo = M.DOL.cuesOpening }) do
    local o = M.dolOffset(dol, t.at)
    local rows = {}
    if o then
      for k = 0, t.rows - 1 do
        local fr = u16(dol, o + k * 6)
        if fr >= 3000 then break end -- the list's end mark (frame 3000)
        rows[#rows + 1] = { fr, u16(dol, o + k * 6 + 2), u16(dol, o + k * 6 + 4) }
      end
    end
    out.cues[name] = rows
  end
  local o = M.dolOffset(dol, M.DOL.help.at)
  if o then for k = 0, M.DOL.help.n - 1 do out.help[k + 1] = u32(dol, o + k * 4) end end
  out.sprites0 = {}
  o = M.dolOffset(dol, M.DOL.sprites.at)
  if o then
    for r = 0, M.DOL.sprites.rows - 1 do
      local p = o + r * 24
      if p + 24 > #dol then break end
      local x, y, w, h = u16(dol, p + 0x10), u16(dol, p + 0x12), u16(dol, p + 0x14), u16(dol, p + 0x16)
      -- round 2: a row's texture word is the NEXT row's +0x00 (UiSprites.texAfter)
      if p + 28 <= #dol and u32(dol, p + 24) == 0 and w > 0 and h > 0 and w <= 1024 and h <= 1024 then
        out.sprites0[r] = { x = x, y = y, w = w, h = h, a = dol:byte(p + 0x0F + 1), f = dol:byte(p + 9) }
      end
    end
  end
  out.balls = {}
  o = M.dolOffset(dol, M.DOL.balls.at)
  local ev = M.dolOffset(dol, M.DOL.balls.events)
  if o and ev then
    for k = 0, M.DOL.balls.rows - 1 do
      local row = {}
      for i, name in ipairs(M.BALL_FIELDS) do
        local n = u32(dol, o + k * 0x30 + i * 4)
        if n > 0 and n < 0x400 then row[name] = u32(dol, ev + n * 0x0C) end
      end
      out.balls[k] = row
    end
  end
  out.pockets = {}
  o = M.dolOffset(dol, M.DOL.pockets.at)
  if o then
    local function list(p, n)
      local t = {}
      local lo = p and M.dolOffset(dol, p)
      if lo and n > 0 and n <= 8 then for k = 0, n - 1 do t[#t + 1] = { msg = u32(dol, lo + k * 12), code = u32(dol, lo + k * 12 + 4), flags = u32(dol, lo + k * 12 + 8) } end end
      return t
    end
    for k = 0, M.DOL.pockets.rows - 1 do
      local p = o + k * M.DOL.pockets.stride
      out.pockets[k + 1] = { title = u32(dol, p + 0x20), field = list(u32(dol, p + 0x24), u32(dol, p + 0x28)),
        battle = list(u32(dol, p + 0x2C), u32(dol, p + 0x30)) }
    end
  end
  -- round 2b: Unown's PC icons by letter (0x80057F94: 28 rows of u32 normal, u32 shiny resources)
  o = M.dolOffset(dol, M.DOL.unownBody.at)
  out.unownBody = {}
  if o then
    for k = 0, M.DOL.unownBody.rows - 1 do
      local a, b = u32(dol, o + k * 8), u32(dol, o + k * 8 + 4)
      out.unownBody[k] = { math.floor(a / 65536), math.floor(b / 65536) }
    end
  end
  o = M.dolOffset(dol, M.DOL.titleSfxFrames.at)
  if o then for k = 0, M.DOL.titleSfxFrames.n - 1 do out.titleSfxFrames[k + 1] = f32(dol, o + k * 4) end end
  -- round 4: the generator scale by size class
  out.genScale = {}
  for cls, at in pairs(M.DOL.genScale) do
    local go = M.dolOffset(dol, at)
    local v = go and f32(dol, go)
    if v and v > 0 and v < 100 then out.genScale[cls] = v end
  end
  return out
end

-- ---- import --------------------------------------------------------------------------------
local function doc(imp)
  imp.front1 = imp.front1 or { version = M.VERSION, textures = {}, models = {}, movies = {}, counts = { tex = 0, models = 0, movies = 0, bytes = 0 } }
  return imp.front1
end

function M.collect(imp, fs, archive)
  if type(archive) ~= "string" or not M.ARCHIVES[archive] then return end
  local d = doc(imp)
  local U = require("src.colosseum.UiAssets")
  local TexCodec = require("src.colosseum.TexCodec")
  for _, e in ipairs(fs.entries) do
    local body = archive == "poke_body" -- round 2b: every picture of poke_body (64 x 64, body### / body###_c)
    local whole = body or M.WHOLE[archive] -- round 5: every picture of the Battle Mode archive
    if e.fileType == 0x12 and e.name and (whole or M.TEX[e.name] or e.name:match(M.TEX_PREFIX)) and not d.textures[e.name] then
      local ok, s = pcall(fs.read, fs, e)
      local rgba, hd
      if ok and s then rgba, hd = U.decode(s) end
      if rgba then
        local file = M.DIR .. e.name .. ".crgb"
        local packed = TexCodec.packRgba(rgba, hd.w, hd.h, true)
        imp:_write(file, packed)
        d.textures[e.name] = { w = hd.w, h = hd.h, file = file, archive = archive }
        if body and e.id then d.bodyById = d.bodyById or {}; d.bodyById[e.id] = e.name end
        if archive == "chara_big" and e.id then d.charaById = d.charaById or {}; d.charaById[e.id] = e.name end -- round 10: the VS card's pictures by file id
        d.counts.tex = d.counts.tex + 1
        d.counts.bytes = d.counts.bytes + #packed
      end
    end
  end
  if archive == "toolbattle_menu" then -- round 10: the VS card's trainer picture rows live in the scene's REL (front/Vs10Import)
    pcall(function()
      for _, e in ipairs(fs.entries) do
        if e.fileType == 0x1C and not d.vsChara then d.vsChara = require("src.colosseum.front.Vs10Import").charaRows(fs:read(e)) end
      end
    end)
  end
  for _, mdl in ipairs(M.MODELS) do
    if mdl.archive == archive and not d.models[mdl.name] then
      local e = fs:find(mdl.name, mdl.type)
      local okr, data = false, nil
      if e then okr, data = pcall(fs.read, fs, e) end
      local dat = okr and data and require("src.colosseum.HalDat").parse(data)
      if dat then
        local Import = require("src.colosseum.ColosseumImport")
        local Cmdl = require("src.colosseum.CmdlFormat")
        local env = { texture = function(img) return imp:_texture(img) end, write = function(p, b) imp:_write(p, b) end,
          digest = Import.digest, modelDir = Import.MODEL_DIR, animDir = Import.ANIM_DIR, compress = Cmdl.compress,
          anims = function(dd, skel, n) return imp:_anims(dd, skel, n) end }
        local okB, rec, why = pcall(M.build, dat, env)
        if okB and rec then
          rec.name, rec.archive = mdl.name, archive
          pcall(M.extras, imp, dat, data, rec, mdl.type, why)
          d.models[mdl.name] = rec
          d.counts.models = d.counts.models + 1
        elseif imp.log then imp.log[#imp.log + 1] = "front1 " .. mdl.name .. ": " .. tostring(okB and why or rec) end
      end
    end
  end
end

-- round 2: the scene's material animation (.cman: logo_demo's logo fades in by an MObj alpha track, its sand /
-- clouds scroll by TObj tracks) and TObj TEV colours (.ctev: the glow cards) - the general model path's
-- importers (models/MatAnimImport, models/TevImport) on the same decode MenuGadget.build made, written next to
-- the .cmdl so CmdlMesh.load attaches them (models/MatAnim's install)
-- round 2: the scene decoded with every joint's materials kept apart (HsdScene's jointTag): logo_demo's logo
-- card and its flash card share one texture / colour, so the merged mesh got BOTH MObjs' alpha tracks and the
-- flash's (alpha 0 from frame 20) hid the logo. Otherwise MenuGadget.build's steps (skinned .cmdl + .canm +
-- lights). Returns the record and the decode.
M.DECODE = { texDecode = false, skin = true, jointTag = function(j) return j end }
function M.build(dat, env)
  local Scene = require("src.colosseum.HsdScene")
  local Cmdl = require("src.colosseum.CmdlFormat")
  local Canm = require("src.colosseum.CanmFormat")
  local ok, res = pcall(Scene.decode, dat, M.DECODE)
  if not (ok and res) then return nil, "decode: " .. tostring(res) end
  if #res.meshes == 0 then return nil, "no meshes" end
  local bytes, info = Cmdl.build(res, function(tex) return env.texture(tex.image) end)
  if not (info and info.joints and info.joints > 0) then return nil, "no skeleton" end
  local id = env.digest(bytes):sub(1, 20)
  local rec = { file = env.modelDir .. id .. ".cmdl", joints = info.joints, skin = info.palette, verts = info.verts,
    tris = info.triangles, mats = info.materials, tex = info.textures, bmin = info.bmin, bmax = info.bmax }
  env.write(rec.file, env.compress(bytes))
  local clips = env.anims(dat, res.skel, info.joints)
  if #clips > 0 then
    rec.anim = env.animDir .. id .. ".canm"
    env.write(rec.anim, Canm.compress(Canm.build(clips, info.joints)))
    rec.clips = {}
    for i, c in ipairs(clips) do rec.clips[i] = math.floor(c.frames + 0.5) end
  end
  local lok, lights = pcall(Scene.lights, dat)
  if lok and lights then
    local q = function(v) return math.floor(v * 1000 + 0.5) / 1000 end
    local inf = {}
    for i = 1, math.min(3, #(lights.infinite or {})) do
      local l = lights.infinite[i]
      inf[i] = { q(l[1]), q(l[2]), q(l[3]), q(l[4]), q(l[5]), q(l[6]) }
    end
    local a = lights.ambient or { 0.5, 0.5, 0.5 }
    rec.lights = { amb = { q(a[1]), q(a[2]), q(a[3]) }, inf = inf }
  end
  return rec, res
end

-- round 2: the materials whose base TObj takes the ALPHA from the texture: alpha map (TObj flags >> 20 & 0xF)
-- REPLACE (5), or BLEND (3) at blending 1 (TObjDesc +0x44: lerp(material alpha, texel alpha, blending)) - the
-- material's own alpha (and its alpha track) does not reach the picture. logo_demo's logo cards: rest alpha 0 with
-- an alpha track at 0 in the looping clip, yet Dolphin shows the logo there. Material numbers as Cmdl.build's.
function M.texAlpha(dat, res)
  local byM = require("src.colosseum.models.MatAnimImport").materialsByMObj(res)
  local out = {}
  for mobj, mats in pairs(byM) do
    local t = dat:ptr(mobj + 8)
    if t then
      local fl = dat:u32(t + 0x40)
      local am = math.floor(fl / 0x100000) % 16
      if am == 5 or (am == 3 and (dat:f32(t + 0x44) or 0) >= 0.999) then for _, k in ipairs(mats) do out[#out + 1] = k end end
    end
  end
  table.sort(out)
  return #out > 0 and out or nil
end

function M.extras(imp, dat, raw, rec, fileType, res)
  local id = type(rec.file) == "string" and rec.file:match("([^/]+)%.cmdl$")
  if not id then return false end
  if type(res) ~= "table" then
    local okS, r2 = pcall(require("src.colosseum.HsdScene").decode, dat, M.DECODE)
    if not (okS and r2) then return false end
    res = r2
  end
  local okM = pcall(require("src.colosseum.models.MatAnimImport").model, imp, dat, res, id, rec, raw, fileType)
  pcall(function() rec.texAlpha = M.texAlpha(dat, res) end)
  local okT = pcall(require("src.colosseum.models.TevImport").write, imp, dat, res, id, rec)
  return okM, okT
end

-- the movies: copied in parts (the disc read in M.PART slices)
function M.movies(imp)
  local d = doc(imp)
  local disc = imp.disc
  if not (disc and disc.find and disc.img) then return end
  for _, name in ipairs(M.MOVIES) do
    local e = disc:find("movie/" .. name .. ".thp")
    if e and e.size and e.size > 0 then
      local parts = 0
      for off = 0, e.size - 1, M.PART do
        local n = math.min(M.PART, e.size - off)
        local s = disc.img:read(e.offset + off, n)
        if not s or #s ~= n then break end
        imp:_write(("%smovies/%s.%03d"):format(M.DIR, name, parts), s)
        parts = parts + 1
      end
      d.movies[name] = { name = name, size = e.size, parts = parts, part = M.PART, dir = M.DIR .. "movies/" }
      d.counts.movies = d.counts.movies + 1
    end
  end
end

function M.write(imp)
  local d = doc(imp)
  pcall(M.movies, imp)
  local okD, dol = pcall(function() return imp.disc and imp.disc:readDol() end)
  local t = M.readDol(okD and dol or nil)
  d.cues, d.help, d.titleSfxFrames, d.sprites0, d.balls = t.cues, t.help, t.titleSfxFrames, t.sprites0, t.balls
  d.pockets = t.pockets -- round 2
  d.unownBody = t.unownBody -- round 2b
  d.genScale = t.genScale -- round 4
  pcall(function() d.battleMode5 = require("src.colosseum.front.BattleMode5Import").read(okD and dol or nil) end) -- round 5: BATTLE MODE's tables
  pcall(function() d.battleMode6 = require("src.colosseum.front.BattleMode6Import").read(okD and dol or nil, imp.commonRel) end) -- round 6: rules, the memo's Size / Search fields
  pcall(function() d.winAnim7 = require("src.colosseum.front.WinAnim7Import").read(okD and dol or nil) end) -- round 7: the windows' sprite / bar animations
  pcall(function() d.battleMode9 = require("src.colosseum.front.BattleMode9Import").read(okD and dol or nil, imp.pocketRel) end) -- round 9: Battle Mode element animations, Check rules, coupons, mart flows
  pcall(function() d.vs10 = require("src.colosseum.front.Vs10Import").read(okD and dol or nil, nil); d.vs10.chara = d.vsChara; d.vsChara = nil end) -- round 10: the VS card's tables
  pcall(function() d.body = M.speciesBody(imp.commonRel) end) -- round 2b: species -> PC icon file ids
  -- round 3: the DOL's own menu textures + their sprite rows
  pcall(function()
    local tex, rows = M.dolTextures(okD and dol or nil)
    d.dolTex, d.dolSprites = {}, rows
    for id, t in pairs(tex) do
      local file = ("%sdoltex_%04X.crgb"):format(M.DIR, id)
      imp:_write(file, (require("src.colosseum.TexCodec").packRgba(t.rgba, t.w, t.h, true)))
      d.dolTex[id] = { file = file, w = t.w, h = t.h }
    end
  end)
  imp:_write(M.PATH, "return " .. require("src.colosseum.ColosseumImport").serialize(d) .. "\n")
  imp.front1 = nil
  if imp.stats then imp.stats.front1 = d.counts end
  return d
end

-- run time: the document (cached on the cache object), or nil on an older cache
function M.load(cache)
  if not cache then return nil end
  if cache._front1 == nil then
    local ok, v = pcall(cache.loadLua, cache, M.PATH)
    cache._front1 = ok and type(v) == "table" and v or false
  end
  return cache._front1 or nil
end

return M
