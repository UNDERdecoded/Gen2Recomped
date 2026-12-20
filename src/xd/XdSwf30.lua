-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE 0x30 SETS' TIMELINE (round 4). No love.* here.
--
-- Round 3 read only the pictures of a 0x30 set (XdPic30). Round 4: the rest of
-- the file is a TAG STREAM in the shape of a Flash movie (docs/xd/FORMATS.md
-- "0x30 sets: the tag stream"), big-endian and packed (no alignment):
--   from +0x30: { u32 tag, u32 size, body[size] } ...
--   tag 0x09  background colour (u8 r, g, b, a)
--   tag 0x2B  frame label (u32 length, the name)
--   tag 0x14 / 0x24  a picture (XdPic30's record inside the body, on a 0x20
--                    boundary of the file; its index = the character id)
--   tag 0x02 / 0x16 / 0x20  a shape: +0 u32 id, +4 u32 fill styles N, +8 u32
--                    their offset (0x1C), +0x10 u32 the path's offset
--                    (0x1C + N x 0x80); fill style = 0x80 bytes: u8 kind
--                    (0x00 solid, 0x10 / 0x12 gradient, 0x40..0x43 picture),
--                    solid: +4 u8 r, g, b, a; gradient: +0x1C u32 stops,
--                    stops of { u32 ratio, u8 r, g, b, a } from +0x20;
--                    picture: +0x64 u32 picture id, +0x68 the fill matrix
--                    (6 x s32: a, b, c, d 16.16; tx, ty in 1/20 px)
--                    the path: a linked list of 0x1C-byte elements { u8 kind,
--                    u32 self, u32 next (- 8 = the next element), u8 flags,
--                    s32 x, s32 y, u32 fill << 16 }: kind 1 = move to (x, y
--                    absolute, a new outline; fill = the 1-based fill style),
--                    kind 2 = an edge by (x, y); next 0 ends the list
--   tag 0x1A  place: +0 u8 flags (1 move, 2 character, 4 matrix, 8 colour),
--             +4 u32 character, +8 u32 depth, +0x0C matrix (a, b, c, d 16.16;
--             tx, ty 1/20 px: x' = a x + c y + tx, y' = b x + d y + ty), +0x24
--             the colour multipliers A, R, G, B (u16 8.8 each + 2 pad), +0x34
--             the adds A, R, G, B (s16 + 2 pad)
--   tag 0x1C / 0x05  remove (the depth at +0 / +4)
--   tag 0x01  show the frame (u32 the frame's number)
--   tag 0x27  a sprite: u16 id, u16 frames; its tags follow up to tag 0x00
--   tag 0x00  the end
-- The units (1/20 pixel, 16.16 scales, 8.8 colour factors) are the movie
-- format's; the screen is the header's 640 x 480.

local S = {}

local byte = string.byte
local function u16(s, o) local a, b = byte(s, o + 1, o + 2); if not b then return 0 end; return a * 256 + b end
local function u32(s, o)
  local a, b, c, d = byte(s, o + 1, o + 4)
  if not d then return 0 end
  return ((a * 256 + b) * 256 + c) * 256 + d
end
local function s32(s, o) local v = u32(s, o); if v >= 0x80000000 then v = v - 0x100000000 end; return v end
local function s16(s, o) local v = u16(s, o); if v >= 0x8000 then v = v - 0x10000 end; return v end
S.u32, S.s32 = u32, s32

S.TAG = { END = 0, SHOW = 1, SHAPE = 2, REMOVE = 5, BG = 9, PIC = 0x14, SHAPE2 = 0x16, PLACE = 0x1A,
  REMOVE2 = 0x1C, SHAPE3 = 0x20, PIC2 = 0x24, SPRITE = 0x27, LABEL = 0x2B }
local T = S.TAG
S.START = 0x30

local function matrix(s, o)
  return { s32(s, o) / 65536, s32(s, o + 4) / 65536, s32(s, o + 8) / 65536, s32(s, o + 12) / 65536,
    s32(s, o + 16) / 20, s32(s, o + 20) / 20 }
end
S.matrix = matrix

-- the tags: { { tag, at (body offset), size } }; stops at a size past the end
function S.tags(s, from)
  local out, o = {}, from or S.START
  while o + 8 <= #s do
    local t, n = u32(s, o), u32(s, o + 4)
    if n > #s - o - 8 then out.bad = o; break end
    out[#out + 1] = { t, o + 8, n }
    o = o + 8 + n
    if t == T.END and o + 8 > #s then break end
  end
  return out
end

local function fillStyle(s, o)
  local kind = byte(s, o + 1)
  local f = { kind = kind }
  if kind == 0 then
    f.colour = { byte(s, o + 5), byte(s, o + 6), byte(s, o + 7), byte(s, o + 8) }
  elseif kind >= 0x40 and kind <= 0x43 then
    f.pic, f.m = u32(s, o + 0x64), matrix(s, o + 0x68)
    if f.pic == 0xFFFF then f.pic = nil end
  elseif kind == 0x10 or kind == 0x12 then
    f.m = matrix(s, o + 4)
    f.stops = {}
    local n = u32(s, o + 0x1C)
    for i = 0, math.min(n, 8) - 1 do
      local p = o + 0x20 + i * 8
      f.stops[#f.stops + 1] = { ratio = u32(s, p), colour = { byte(s, p + 5), byte(s, p + 6), byte(s, p + 7), byte(s, p + 8) } }
    end
  end
  return f
end

-- a shape's body -> { id, fills, outlines = { { style = fill style, points = {x, y, ...} } }, box }
-- The path is a chain of records { u8 kind, u32 data (= own + 0x0C), u32 the NEXT record
-- (0 = the end) } (offsets from the body):
--   kind 1  a style change: +0x0C u8 flags (1 move to, 2 fill 0, 4 fill 1, 8 line,
--           0x10 new styles), +0x10 s32 x, +0x14 s32 y (absolute), +0x18 u8 fill 0,
--           +0x19 u8 fill 1 (1-based into the current styles); with new styles,
--           +0x1C u32 their count, +0x20 u32 their offset (0x80 each) - the
--           indexes then name the new list
--   kind 2  a straight edge: +0x10 s32 dx, +0x14 s32 dy
--   kind 3  a curve (RECONSTRUCTED: control dx, dy at +0x10, anchor dx, dy at +0x18)
-- Every move to starts a new outline with the fill set at that point.
function S.shape(s, b, size)
  local sh = { id = u32(s, b), fills = {}, outlines = {} }
  local n, fo, po = u32(s, b + 4), u32(s, b + 8), u32(s, b + 0x10)
  for i = 0, math.min(n, 16) - 1 do sh.fills[i + 1] = fillStyle(s, b + fo + i * 0x80) end
  local styles = sh.fills
  local p, cur, x, y, guard = po, nil, 0, 0, 0
  local fill0, fill1 = 0, 0
  local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
  local function point(px, py)
    if not cur then return end
    local n = #cur.points
    cur.points[n + 1], cur.points[n + 2] = px, py
    x0, y0, x1, y1 = math.min(x0, px), math.min(y0, py), math.max(x1, px), math.max(y1, py)
  end
  while p and p > 0 and p + 0x18 <= size and guard < 4096 do
    guard = guard + 1
    local kind = byte(s, b + p + 1)
    if kind == 1 then
      local fl = byte(s, b + p + 0x0D)
      if math.floor(fl / 16) % 2 == 1 then
        local cnt, off = u32(s, b + p + 0x1C), u32(s, b + p + 0x20)
        if cnt and off and cnt <= 16 and off + cnt * 0x80 <= size then
          styles = {}
          for i = 0, cnt - 1 do styles[i + 1] = fillStyle(s, b + off + i * 0x80) end
          for _, f in ipairs(styles) do sh.fills[#sh.fills + 1] = f end
        end
      end
      if math.floor(fl / 2) % 2 == 1 then fill0 = byte(s, b + p + 0x19) end
      if math.floor(fl / 4) % 2 == 1 then fill1 = byte(s, b + p + 0x1A) end
      if fl % 2 == 1 then
        x, y = s32(s, b + p + 0x10) / 20, s32(s, b + p + 0x14) / 20
        local fi = (fill1 and fill1 > 0) and fill1 or fill0
        cur = { fill = fi, style = styles[fi], points = {} }
        sh.outlines[#sh.outlines + 1] = cur
        point(x, y)
      end
    elseif kind == 2 then
      if not cur then -- edges with no move to: an outline from the pen's place (0, 0 at the start)
        local fi = (fill1 and fill1 > 0) and fill1 or fill0
        cur = { fill = fi, style = styles[fi], points = {} }
        sh.outlines[#sh.outlines + 1] = cur
        point(x, y)
      end
      x, y = x + s32(s, b + p + 0x10) / 20, y + s32(s, b + p + 0x14) / 20
      point(x, y)
    elseif kind == 3 then
      local cx, cy = x + s32(s, b + p + 0x10) / 20, y + s32(s, b + p + 0x14) / 20
      local ax, ay = cx + s32(s, b + p + 0x18) / 20, cy + s32(s, b + p + 0x1C) / 20
      for k = 1, 4 do
        local t = k / 4
        local u = 1 - t
        point(u * u * x + 2 * u * t * cx + t * t * ax, u * u * y + 2 * u * t * cy + t * t * ay)
      end
      x, y = ax, ay
    end
    local nx = u32(s, b + p + 8)
    if not nx or nx == 0 or nx <= p then break end
    p = nx
  end
  -- drop empty outlines (a move to with no edges) and those with no style
  local keep = {}
  for _, o in ipairs(sh.outlines) do if #o.points >= 6 and o.style then keep[#keep + 1] = o end end
  sh.outlines = keep
  if x0 <= x1 then sh.box = { x0, y0, x1, y1 } end
  return sh
end

-- a place body -> { flags, char, depth, m, cx }
function S.place(s, b)
  local f = byte(s, b + 1)
  local p = { flags = f, move = f % 2 == 1, char = u32(s, b + 4), depth = u32(s, b + 8) }
  if math.floor(f / 4) % 2 == 1 then p.m = matrix(s, b + 0x0C) end
  if math.floor(f / 8) % 2 == 1 then
    p.cx = { u16(s, b + 0x24) / 256, u16(s, b + 0x28) / 256, u16(s, b + 0x2C) / 256, u16(s, b + 0x30) / 256,
      s16(s, b + 0x34) / 255, s16(s, b + 0x38) / 255, s16(s, b + 0x3C) / 255, s16(s, b + 0x40) / 255 }
  end
  if math.floor(f / 2) % 2 == 0 then p.char = nil end
  return p
end

-- the picture record inside a picture tag's body (XdPic30.record), searched on 0x20 boundaries
local function picIn(s, b, size)
  local P = require("src.xd.XdPic30")
  local o = math.ceil(b / 0x20) * 0x20
  while o + 0xA0 <= b + size do
    local r = P.record(s, o)
    if r then return r end
    o = o + 0x20
  end
end

-- the whole set -> movie
function S.parse(s)
  local P = require("src.xd.XdPic30")
  local hd, why = P.header(s)
  if not hd then return nil, why end
  local mv = { header = hd, fps = hd.fps or 60, w = hd.screenW, h = hd.screenH, pics = {}, shapes = {}, sprites = {},
    main = { frames = {}, labels = {} } }
  local tl = mv.main
  local ops = {}
  local outer -- the main timeline's pending frame while a sprite's tags are read
  local tags = S.tags(s)
  for _, tg in ipairs(tags) do
    local t, b, n = tg[1], tg[2], tg[3]
    if t == T.SHOW then
      tl.frames[#tl.frames + 1] = ops; ops = {}
    elseif t == T.PLACE then
      ops[#ops + 1] = S.place(s, b)
    elseif t == T.REMOVE2 then
      ops[#ops + 1] = { remove = u16(s, b) }
    elseif t == T.REMOVE then
      ops[#ops + 1] = { remove = u32(s, b + 4) }
    elseif t == T.SHAPE or t == T.SHAPE2 or t == T.SHAPE3 then
      local ok, sh = pcall(S.shape, s, b, n)
      if ok and sh then mv.shapes[sh.id] = sh end
    elseif t == T.PIC or t == T.PIC2 then
      local r = picIn(s, b, n)
      if r then mv.pics[r.index] = r end
    elseif t == T.BG then
      mv.bg = { byte(s, b + 1), byte(s, b + 2), byte(s, b + 3), byte(s, b + 4) }
    elseif t == T.LABEL then
      -- u32 (4), then the name up to its NUL
      local name = s:sub(b + 5, b + n):gsub("%z.*$", "")
      tl.labels[name] = #tl.frames + 1
    elseif t == T.SPRITE then
      outer = { tl = tl, ops = ops }
      local id = u16(s, b)
      tl, ops = { id = id, count = u16(s, b + 2), frames = {}, labels = {} }, {}
      mv.sprites[id] = tl
    elseif t == T.END then
      if #ops > 0 then tl.frames[#tl.frames + 1] = ops end
      if outer then tl, ops, outer = outer.tl, outer.ops, nil else ops = {} end
    end
  end
  if #ops > 0 then tl.frames[#tl.frames + 1] = ops end
  mv.frames = #mv.main.frames
  return mv
end

-- ---- the display list -------------------------------------------------------------------------
-- a timeline's state after `frame` frames (1-based): { [depth] = { char, m, cx } }
local function apply(list, op)
  if op.remove then list[op.remove] = nil; return end
  local cur = list[op.depth]
  if op.move and cur then
    if op.char then cur = { char = op.char, m = cur.m, cx = cur.cx, born = cur.born } end
  else
    cur = { char = op.char, born = op.frame }
  end
  if op.m then cur.m = op.m end
  if op.cx then cur.cx = op.cx end
  list[op.depth] = cur
end

function S.state(tl, frame)
  local list = {}
  frame = math.max(1, math.min(frame, #tl.frames))
  for f = 1, frame do
    for _, op in ipairs(tl.frames[f] or {}) do op.frame = op.frame or f; apply(list, op) end
  end
  return list
end

-- an incremental player: P = S.player(tl); P:to(frame) -> list (rewinds when going back)
function S.player(tl)
  local p = { tl = tl, frame = 0, list = {} }
  function p:to(frame)
    frame = math.max(1, math.min(math.floor(frame), #self.tl.frames))
    if frame < self.frame then self.frame, self.list = 0, {} end
    for f = self.frame + 1, frame do
      for _, op in ipairs(self.tl.frames[f] or {}) do op.frame = op.frame or f; apply(self.list, op) end
    end
    self.frame = frame
    return self.list
  end
  return p
end

-- sorted depths of a list
function S.depths(list)
  local d = {}
  for k in pairs(list) do d[#d + 1] = k end
  table.sort(d)
  return d
end

-- 3 x 2 matrix product: parent * child
function S.mul(p, c)
  return { p[1] * c[1] + p[3] * c[2], p[2] * c[1] + p[4] * c[2], p[1] * c[3] + p[3] * c[4], p[2] * c[3] + p[4] * c[4],
    p[1] * c[5] + p[3] * c[6] + p[5], p[2] * c[5] + p[4] * c[6] + p[6] }
end
S.IDENTITY = { 1, 0, 0, 1, 0, 0 }

-- colour transform product (multipliers multiply; adds are scaled by the parent's multiplier then added)
function S.cxmul(p, c)
  if not p then return c end
  if not c then return p end
  return { p[1] * c[1], p[2] * c[2], p[3] * c[3], p[4] * c[4],
    p[5] + p[1] * c[5], p[6] + p[2] * c[6], p[7] + p[3] * c[7], p[8] + p[4] * c[8] }
end

return S
