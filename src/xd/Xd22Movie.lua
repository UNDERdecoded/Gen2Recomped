-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- XD ROUND 22 (XD-STORY): THE SCRIPTS' MOVIES (installed by Xd22Story).
--   * 38.34 (id) (0x801C0FB4 -> 0x801257F4): the room's TV table row `id` (Xd22MovieImport: the
--     floor's +0x28 record) - kind 1 starts its movie (+0x0C, the movie archive) on a render
--     target of +0x04 x +0x06 (0x80102404) through the THP player 0x801E3D8C (loop = +0x01) and
--     puts it on the TV's screen model (+0x08 / +0x10, 0x800F89F4). M6_junk_1F's ev_ren_news
--     (story 660) zooms the camera onto the TV, 38.34 (1) = tv_news_ren, the narration 40.17 x 3
--     (start.dol's table: 54407 .. 54409), then 38.50 puts the screensaver back.
--   * 38.50 (movie, loop, -, model, w, h) (0x801C14DC -> 0x801256A0): a movie archive straight on
--     a TV model - the common script's tv_flag_check (every room's modify_floor) puts the
--     screensaver (tv_scsaver 0x996 / tv_scsaver_latest 0x9C6) on the room's TV at 64 x 48.
--   * 40.17 (message, a, b, window) (0x801C2A4C -> 0x801172CC): a system window with a message
--     of start.dol's tables (the news narration, window 4); 40.18 (k) (0x801172AC) its end.
-- The port plays the movie with front/ThpMovie (the THP decoder, its frame offsets counted from
-- the data entry: `dataAt`). DRAWN: a 38.34 movie (the scene's camera is on the TV) is drawn
-- over the field, centred, 4:3 at 62 % of the view's height (RECONSTRUCTED placement: the TV's
-- screen model / texture slot 0x800F89F4 binds is not read, so the frame is not mapped onto the
-- TV mesh). A 38.50 screensaver is started and kept (not drawn: same gap).
-- A cache without xd_movie22 (imported before round 22) plays nothing (logged once).
-- No game data here.

local M = { stats = { started = 0, missing = 0, frames = 0, narrations = 0 } }
M.VIEW_H = 0.62

local function A(n, k) local v = n and n.top and n.top(k); if v and type(v.v) == "number" then return v.v end; return 0 end

function M.doc(f)
  if not f then return nil end
  if f._xd22movie == nil then f._xd22movie = require("src.xd.Xd22MovieImport").load(f.cache) or false end
  return f._xd22movie or nil
end

-- (pure) the TV row with this id
function M.tvRow(rows, id)
  for _, r in ipairs(rows or {}) do if r.id == id then return r end end
  return nil
end

-- (pure) the draw rectangle: 4:3 centred at VIEW_H of the view's height
function M.rect(view, w, h)
  local hh = view.h * M.VIEW_H
  local ww = hh * (w or 4) / (h or 3)
  return view.x + (view.w - ww) / 2, view.y + (view.h - hh) / 2, ww, hh
end

-- start a movie archive: { mv, loop, id }; nil, why
function M.start(s, archive, loop, why)
  local doc = M.doc(s.f)
  local rec = doc and doc.movies and doc.movies[archive]
  if not rec then
    M.stats.missing = M.stats.missing + 1
    if s.log then pcall(s.log, s, ("xd22 movie %s (%s): not in this cache (re-import for the movies)"):format(tostring(archive), tostring(why))) end
    return nil, "no movie"
  end
  local T = require("src.colosseum.front.ThpMovie")
  local ok, mv = pcall(T.open, s.f.cache, rec, {})
  if not (ok and mv) then
    if s.log then pcall(s.log, s, ("xd22 movie %s (%s): the THP player did not open: %s"):format(tostring(rec.name), tostring(why), tostring(mv))) end -- xd20 (r24 story)
    return nil, tostring(mv)
  end
  mv.pos = mv.h.first + (rec.dataAt or 0)
  M.stats.started = M.stats.started + 1
  if s.log then pcall(s.log, s, ("xd22 movie %s %s (%d frames, %.2f fps, %s)"):format(rec.name, tostring(why), mv.h.frames, mv.h.fps, loop and "loop" or "once")) end
  return { mv = mv, loop = loop, rec = rec, archive = archive, first = mv.pos }
end

function M.stop(s, key)
  local m = s[key]
  if m and m.mv then pcall(m.mv.stop, m.mv) end
  s[key] = nil
end

function M.update(s, dt)
  for _, key in ipairs({ "movie22", "tv22" }) do
    local m = s[key]
    if m and m.mv then
      local done = m.mv:update(dt)
      if done then
        if m.loop then -- the THP player's loop: from the first frame again
          local mv = m.mv
          mv.done, mv.ended, mv.t, mv.frame, mv.index, mv.pos, mv.size = false, false, 0, -1, 0, m.first, mv.h.firstSize
        else M.stop(s, key) end
      end
      M.stats.frames = M.stats.frames + 1
    end
  end
end

function M.draw(s, L)
  local m = s.movie22
  if not (m and m.mv and m.mv.image and L and L.view) then return end
  local g = love.graphics
  local x, y, w, h = M.rect(L.view, 4, 3)
  g.setColor(0, 0, 0, 1)
  g.rectangle("fill", x, y, w, h)
  m.mv:draw(x, y, w, h)
  g.setColor(1, 1, 1, 1)
end

function M.natives(s, nat)
  nat[38] = nat[38] or {}
  nat[40] = nat[40] or {}
  nat[38][34] = function(_, _, n)
    local id = A(n, 1)
    local doc = M.doc(s.f)
    local rid = s.rec and s.rec.field and s.rec.field.rid
    local row = doc and doc.tv and M.tvRow(doc.tv[rid], id)
    if not row and s.log then pcall(s.log, s, ("xd22 38.34 row %s: no TV row for floor %s (rows %s)"):format(tostring(id), tostring(rid), tostring(doc and doc.tv and doc.tv[rid] and #doc.tv[rid]))) end -- xd20 (r24 story)
    M.stop(s, "movie22")
    if row and row.kind == 1 then s.movie22 = M.start(s, row.movie, row.loop ~= 0, "38.34 row " .. id) end
    return 1
  end
  nat[38][50] = function(_, _, n)
    M.stop(s, "movie22") -- the scene's movie ends: the TV shows this one
    M.stop(s, "tv22")
    s.tv22 = M.start(s, A(n, 1), A(n, 2) ~= 0, "38.50 TV")
    return 1
  end
  nat[40][17] = function(_, th, n)
    M.stats.narrations = M.stats.narrations + 1
    return s:message(th, A(n, 1), nil, false)
  end
  nat[40][18] = function() return 0 end
end

function M.install(XS)
  if M._done then return end
  M._done = true
  local oNat = XS.natives
  XS.natives = function(s)
    local nat = oNat(s)
    pcall(M.natives, s, nat)
    return nat
  end
  local oLoad = XS.loadRoom
  XS.loadRoom = function(s, rec)
    M.stop(s, "movie22"); M.stop(s, "tv22")
    local r = oLoad(s, rec)
    local ev = s.f and s.f.events
    if ev and not ev._xd22movie then
      ev._xd22movie = true
      local oDraw = ev.draw
      ev.draw = function(e, L, ...)
        pcall(M.draw, e.f and e.f.scripts or s, L)
        return oDraw(e, L, ...)
      end
    end
    return r
  end
  local oUpd = XS.update
  XS.update = function(s, dt)
    pcall(M.update, s, dt)
    return oUpd(s, dt)
  end
end

return M
