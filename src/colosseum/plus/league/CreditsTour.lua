-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-LEAGUE-7 (tag "-- league7"): what plays BEHIND the RETRO RECOMPED credits roll (plus/league/LeagueFame).
--   * THE TOUR: slow camera pans over the places of the journey - the OUTSKIRT STAND, PHENAC, PYRITE, AGATE, Colosseum+'s
--     towns, VICTORY ROAD and the ORRE LEAGUE - each a picture of the REAL room rendered on the player's own machine from
--     their own game (src/colosseum/LoadPics: the 40-degree establishing shot every room gets the first time it is up;
--     colosseum_loadpics/ in the save folder). Nothing is shipped. Each place is panned and slowly zoomed for M.SHOT
--     seconds and cross-faded into the next; a dark band behind the roll keeps the text readable (phone and desktop).
--     The HALL OF FAME itself is pictured when the roll starts if it has no picture yet, so a tour always has one place;
--     with no picture at all the roll keeps its night sky.
--   * THE MUSIC: the game's own ending song (the one the disc's staff roll requests; Round45Import finds it by shape on the
--     player's disc at import time - no id here), faded in after the room's music fades out, faded out when the roll ends
--     or is skipped, then stopped so the next room's own music starts clean. No song found -> the room's music plays on.
-- No game data in this file.

local M = {}
M.ON = true
M.MUSIC = true
M.SHOT = 10.0          -- seconds a place is on screen (cross-fade included)
M.XFADE = 1.8          -- seconds of cross-fade between two places
M.DIM = 0.42           -- the whole picture darkened by this
M.BAND = 0.5           -- and the centre band (behind the roll) by this much more (p7a: bright Agate greens under the legal lines)
M.ROOM_OUT = 1.0       -- seconds the room's music fades out before the credits song
M.SONG_IN = 2500       -- ms the credits song fades in
M.SONG_OUT = 1.6       -- seconds the credits song fades out at the end / on a skip
M.MIN_PLACES = 4       -- fewer listed places pictured -> other pictured rooms join the tour
M.MAX_PLACES = 10
-- the journey, in story order (room names: the disc's archive names, or a Colosseum+ room id)
M.PLACES = {
  "S1_out", "M1_out", "M2_out", "M3_out", "plus:driftwood_town", "plus:saltwind_cove", "plus:vr_spring",
  "plus:league_plaza", "plus:league_lobby", "plus:league_champ", "plus:league_fame",
}
M.HERE = "plus:league_fame" -- the room the roll plays in: pictured on the spot when it has no picture yet
M.stats = { tours = 0, shots = 0, loads = 0, releases = 0, captures = 0, songs = 0, nosong = 0, fadeOuts = 0 }

local floor, max, min, sin, cos = math.floor, math.max, math.min, math.sin, math.cos

local function LP() local ok, m = pcall(require, "src.colosseum.LoadPics"); return ok and type(m) == "table" and m or nil end

-- pure: the tour's rooms - the listed places that have a picture, in order; when fewer than minN, other pictured rooms
-- (Colosseum+ rooms first, then by name) join until maxN. has(room) -> true when the room's picture file exists.
function M.pick(rooms, places, has, minN, maxN)
  minN, maxN = minN or M.MIN_PLACES, maxN or M.MAX_PLACES
  local out, seen = {}, {}
  for _, r in ipairs(places or M.PLACES) do
    if #out >= maxN then break end
    if rooms[r] and not seen[r] and has(r) then out[#out + 1] = r; seen[r] = true end
  end
  if #out < minN then
    local extra = {}
    for r in pairs(rooms) do if not seen[r] and has(r) then extra[#extra + 1] = r end end
    table.sort(extra, function(a, b)
      local pa, pb = a:find("^plus:") ~= nil, b:find("^plus:") ~= nil
      if pa ~= pb then return pa end
      return a < b
    end)
    for _, r in ipairs(extra) do if #out >= minN then break end; out[#out + 1] = r end
  end
  return out
end

-- pure: the shot playing at tour time t -> index i (1-based, wraps), local time lt, the next shot's index and the
-- cross-fade weight of the next one (0 until the last M.XFADE seconds of the shot)
function M.at(t, n, shot, xfade)
  shot, xfade = shot or M.SHOT, xfade or M.XFADE
  if n <= 0 then return nil end
  local k = floor(max(0, t) / shot)
  local i = (k % n) + 1
  local lt = max(0, t) - k * shot
  local j = (i % n) + 1
  local w = 0
  if n > 1 and lt > shot - xfade then w = (lt - (shot - xfade)) / xfade end
  return i, lt, j, min(1, max(0, w))
end

-- pure: the camera of shot number k (the k-th shot of the tour, 1-based) at u = 0..1 through it (it runs on through the
-- next cross-fade): -> scale (>= 1, of a picture that already covers the view), px, py (-1..1 of the spare width / height)
local PATHS = { { -1, 0.35, 1, -0.2 }, { 0.9, -0.5, -0.8, 0.4 }, { -0.3, 1, 0.4, -0.9 }, { 1, 0.6, -1, 0.1 } }
function M.cam(k, u)
  u = min(1, max(0, u))
  local e = u * u * (3 - 2 * u) * 0.35 + u * 0.65 -- gentle start and end, never still
  local zin = (k % 2) == 1
  local s0, s1 = 1.06, 1.2
  if not zin then s0, s1 = s1, s0 end
  local p = PATHS[((k - 1) % #PATHS) + 1]
  return s0 + (s1 - s0) * e, p[1] + (p[3] - p[1]) * e, p[2] + (p[4] - p[2]) * e
end

-- pure: about how long the roll runs (s) - its lines scroll in from the bottom and out of the top at `scroll` px/s of a
-- 480 px view, then the cards (heights: LeagueFame's styles at 480 px, near enough)
M.STYLE_H = { title = 34, head = 24, line = 20, small = 16 }
function M.rollSecs(lines, cards, scroll)
  local h = 490
  for _, ln in ipairs(lines or {}) do h = h + (ln.gap or 0) + (M.STYLE_H[ln.style] or 20) end
  local s = h / (scroll or 34)
  for _, c in ipairs(cards or {}) do s = s + (c.secs or 4) end
  return s
end
-- pure: a place's seconds so the whole journey fits the roll once (between SHOT_MIN and SHOT)
M.SHOT_MIN = 5.5
function M.shotFor(secs, n)
  if not n or n <= 0 then return M.SHOT end
  return min(M.SHOT, max(M.SHOT_MIN, (secs or 0) / n))
end

-- ---- the pictures (decoded when a place comes up, released when it is gone) ------------------------------------------
local function picPath(L, room)
  local rec = L.index().rooms[room]
  local file = rec and rec.file
  if file and love.filesystem.getInfo(L.DIR .. "/" .. file) then return L.DIR .. "/" .. file end
  return nil
end

function M.build(tr, f)
  local L = LP()
  if not L then tr.rooms = {}; return end
  local idx = L.index()
  local rooms = M.pick(idx.rooms or {}, M.PLACES, function(r) return picPath(L, r) ~= nil end)
  tr.rooms, tr.titles = rooms, tr.titles or {}
  -- the shot length is set once (a picture joining later must not jump the camera); the HALL OF FAME's picture being
  -- taken counts already
  if not tr.shot or (tr.shotN or 0) == 0 then
    local n = #rooms
    if tr.captured then local have = false; for _, r in ipairs(rooms) do if r == M.HERE then have = true end end; if not have then n = n + 1 end end
    tr.shot, tr.shotN = M.shotFor(tr.secs, n), #rooms
    tr.xfade = min(M.XFADE, tr.shot * 0.3)
  end
  for _, r in ipairs(rooms) do if not tr.titles[r] then local ok, t = pcall(L.title, r, f); tr.titles[r] = ok and t or r end end
end

local function image(tr, room)
  tr.imgs = tr.imgs or {}
  local e = tr.imgs[room]
  if e ~= nil then return e or nil end
  local L = LP()
  local path = L and picPath(L, room)
  local img = false
  if path then
    local ok, im = pcall(love.graphics.newImage, path)
    if ok and im then pcall(im.setFilter, im, "linear", "linear"); img = im; M.stats.loads = M.stats.loads + 1 end
  end
  tr.imgs[room] = img
  return img or nil
end

-- keep only the pictures of the rooms named in `keep`
local function trim(tr, keep)
  for r, im in pairs(tr.imgs or {}) do
    if not keep[r] then
      if im then pcall(im.release, im); M.stats.releases = M.stats.releases + 1 end
      tr.imgs[r] = nil
    end
  end
end

function M.release(tr)
  if not tr then return end
  trim(tr, {})
end

-- the room the roll plays in, pictured now if it has none (LoadPics' own capture, as plus/town/MapMarks does when the
-- map opens in a town without a picture; the file arrives from LoadPics' thread a moment later)
local function captureHere(tr, f)
  local L = LP()
  if not (L and L.ON and f and f.rec and f.rec.name == M.HERE and type(f.draw3d) == "function") then return end
  if picPath(L, M.HERE) then return end
  local g = love.graphics
  g.push("all") -- (the panel draws on after this: its canvas, transform and scissor come back)
  pcall(function()
    local rec = L.index().rooms[M.HERE]
    L.pending = { room = M.HERE, t0 = 0, counts = { models = rec and rec.models or 0, textures = rec and rec.textures or 0, pieces = rec and rec.pieces or 0 }, picture = true }
    if L.capture({ game = f }) then M.stats.captures = M.stats.captures + 1; tr.captured = true end
  end)
  g.pop()
end

-- ---- the music ------------------------------------------------------------------------------------------------------
local function CM() return package.loaded["src.colosseum.ColosseumMusic"] end
local function endingSong(f)
  if not (f and f.cache) then return nil end
  if f._r45 == nil then local ok, d = pcall(function() return require("src.colosseum.Round45Import").load(f.cache) end); f._r45 = ok and d or false end
  local d = f._r45
  return d and d.ending and d.ending.song or nil
end

-- every frame of the roll (from the draw: it has the field)
function M.music(tr, f, t)
  if not M.MUSIC or tr.songOut then return end
  if tr.song == nil then
    tr.song = endingSong(f) or false
    if not tr.song then M.stats.nosong = M.stats.nosong + 1; return end
    local C = CM()
    if C then tr.prevId = C.currentId; pcall(C.volume, 0, M.ROOM_OUT * 1000) end
  end
  if tr.song and not tr.songOn and t >= M.ROOM_OUT then
    tr.songOn = true
    local C = CM() or select(2, pcall(require, "src.colosseum.ColosseumMusic"))
    if type(C) == "table" then
      local ok, played = pcall(C.request, tr.song, M.SONG_IN, 127, f.cache)
      if ok and played then M.stats.songs = M.stats.songs + 1 end
    end
  end
end

-- the roll ended or was skipped: the credits song fades out -> seconds to wait before M.musicStop (0 = nothing playing)
function M.musicOut(tr)
  if not (tr and tr.songOn) or tr.songOut then return 0 end
  tr.songOut = true
  local C = CM()
  if C then pcall(C.volume, 0, M.SONG_OUT * 1000) end
  M.stats.fadeOuts = M.stats.fadeOuts + 1
  return M.SONG_OUT
end

-- after the fade: stop it, so the next room's music request starts its own song
function M.musicStop(tr)
  if not (tr and tr.songOn) then return end
  local C = CM()
  if C and C.currentId == tr.song then pcall(C.stop) end
end

-- ---- the draw (LeagueFame's credits, under the roll) ----------------------------------------------------------------
-- -> true when the tour drew a picture (false: the caller draws its night sky). caption(text, x, y, alpha) draws the
-- place's name (the caller's font).
function M.draw(st, f, vx, vy, vw, vh, u, a0, caption)
  if not M.ON then return false end
  local tr = st.tour
  if not tr then
    tr = { t0 = st.t, checks = 0 }
    st.tour = tr
    M.stats.tours = M.stats.tours + 1
    local LFm = package.loaded["src.colosseum.plus.league.LeagueFame"]
    tr.secs = M.rollSecs(st.lines, st.cards, LFm and LFm.SCROLL or 34)
    captureHere(tr, f)
    M.build(tr, f)
    tr.nextCheck = st.t + 1.0
  end
  local t = st.t - tr.t0
  pcall(M.music, tr, f, t)
  -- a picture taken on the spot arrives a moment later: look again a few times
  if tr.checks < 6 and st.t >= tr.nextCheck then
    tr.checks, tr.nextCheck = tr.checks + 1, st.t + 1.0
    if tr.captured or #tr.rooms == 0 then local n0 = #tr.rooms; M.build(tr, f); if n0 == 0 and #tr.rooms > 0 then tr.base = t end end
  end
  local n = #tr.rooms
  if n == 0 then return false end
  local g = love.graphics
  local SHOT, XF = tr.shot or M.SHOT, tr.xfade or M.XFADE
  local tt = t - (tr.base or 0)
  local i, lt, j, w = M.at(tt, n, SHOT, XF)
  local k = floor(max(0, tt) / SHOT) + 1 -- the shot's number (its camera path)
  trim(tr, { [tr.rooms[i]] = true, [tr.rooms[j]] = true })
  if lt > SHOT * 0.5 then image(tr, tr.rooms[j]) end -- the next one decoded half way through (not at the cross-fade)
  g.setColor(0, 0, 0, a0); g.rectangle("fill", vx, vy, vw, vh)
  local function one(room, kk, uu, alpha)
    local img = image(tr, room)
    if not img or alpha <= 0 then return end
    local iw, ih = img:getDimensions()
    local s, px, py = M.cam(kk, uu)
    local base = max(vw / iw, vh / ih) * s
    local dw, dh = iw * base, ih * base
    local x = vx + (vw - dw) / 2 + px * (dw - vw) / 2
    local y = vy + (vh - dh) / 2 + py * (dh - vh) / 2
    g.setColor(1, 1, 1, alpha)
    g.draw(img, x, y, 0, base, base)
  end
  local span = SHOT + XF
  g.setScissor(floor(vx), floor(vy), floor(vw + 0.5), floor(vh + 0.5))
  one(tr.rooms[i], k, (lt + (k > 1 and n > 1 and XF or 0)) / span, a0)
  if w > 0 then one(tr.rooms[j], k + 1, (lt - (SHOT - XF)) / span, a0 * w) end
  g.setScissor()
  M.stats.shots = max(M.stats.shots, k)
  -- the dim: all over, and a soft band down the middle where the roll scrolls
  g.setColor(0, 0, 0, M.DIM * a0); g.rectangle("fill", vx, vy, vw, vh)
  local bw = min(vw, 600 * u)
  local soft = min(bw * 0.25, 90 * u)
  local NB = 12
  local cx = vx + vw / 2
  for b = 0, NB - 1 do -- (NB nested strips: the middle gets all of them, the soft edges fewer)
    local half = bw / 2 - soft + soft * (1 - b / NB)
    g.setColor(0, 0, 0, M.BAND * a0 / NB)
    local x0, x1 = floor(cx - half + 0.5), floor(cx + half + 0.5)
    g.rectangle("fill", x0, vy, x1 - x0, vh)
  end
  -- the place's name, bottom left, with its picture
  local title = tr.titles and tr.titles[tr.rooms[i]]
  if title and caption then
    local alpha = a0 * min(1, lt / 1.2, max(0, (SHOT - XF - lt) / 0.8))
    if alpha > 0 then pcall(caption, title, vx + 18 * u, vy + vh - 30 * u, alpha) end
  end
  return true
end

return M
