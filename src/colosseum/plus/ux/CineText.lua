-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CINEMATIC TEXT round 1 (user 2026-12-22: "in colosseum+ the text that appears in the routes cinematics could
-- you make it smoother? It's currently kind of pixelated"). -- cinetext1
--
-- Why it was pixelated:
--   * the scene TITLE card (plus/space/SpaceScene.drawScreen: every road flyover's road / highlight / "TO ..." title, every
--     + quest's area title) printed LOVE's 12 px default font SCALED 2x..5x (`g.print(text, x, y, 0, sc)`), and the app's
--     default filter is "nearest" (main.lua) - big blocky glyphs; in a + room with a look module (SpaceLook / LegendLook /
--     Lava / Ocean...) it was even drawn INTO the 3D canvas (3D RESOLUTION / RENDER SCALE, e.g. 0.75) and upscaled again;
--   * the rocket's countdown (SpaceLook: "T - n" / "LIFTOFF") the same way;
--   * the road's toasts (the road title on arrival, a roadblock's banner, a stop's banner, the loading bar's title) and the
--     prologue's chapter card used fonts made under the "nearest" default, drawn at half-pixel centred spots (uneven
--     glyph columns), with a linear pop of alpha.
-- What this does: every one of those draws in SCREEN space (never inside the 3D canvas) with a font rasterised at the
-- size it is shown (LOVE's newFont at the window's DPI scale: phones / HiDPI get real pixels), LINEAR filtered, at
-- sub-pixel positions, with a soft drop shadow + faint outline for legibility over bright sky; titles fade with eased
-- alpha and slide a few pixels into place (the gold rule grows from the centre). The look stays the game's title look
-- (dark rounded panel, white / warm text, the gold rule). M.ON = false restores the old drawing (the "before" frames).
--
-- Hooks (one tagged "-- cinetext1" line each): SpaceScene.drawScreen (title left to us), SceneCam.drawOverlay (draws the
-- scene title + countdown in screen space; skip hint font), SpaceLook's countdown, RoadPatch.drawHud (three banners) +
-- drawLoading (title font), Prologue.draw (chapter card fonts).

local M = {}
M.ON = true
M.SHADOW = true
M.stats = { fonts = 0, titles = 0, banners = 0, countdowns = 0 }
M.overlayLive = false -- set by SceneCam.install once its screen-space overlay hook is in (the scene title is ours then)

local min, max, floor = math.min, math.max, math.floor

-- ---- easing (pure) ---------------------------------------------------------------------------------------------------
function M.clamp01(x) return x < 0 and 0 or (x > 1 and 1 or x) end
function M.smooth(x) x = M.clamp01(x); return x * x * (3 - 2 * x) end
function M.easeOut(x) x = M.clamp01(x); local k = 1 - x; return 1 - k * k * k end

-- a card's alpha / slide from its age and life: in over IN s (eased), out over OUT s (eased) -> alpha, slide (1 -> 0)
M.IN, M.OUT = 0.55, 0.6
function M.envelope(age, life, inS, outS)
  inS, outS = inS or M.IN, outS or M.OUT
  local a = min(M.smooth(age / inS), M.smooth((life - age) / outS))
  local slide = 1 - M.easeOut(age / (inS * 1.15))
  return a, slide
end

-- ---- fonts -------------------------------------------------------------------------------------------------------------
-- rasterised at the drawn size (integer px; LOVE applies the window's DPI scale), linear filtered, cached per size
M._fonts = {}
M.MIN_PX, M.MAX_PX = 9, 160
function M.font(px, fld)
  local g = love.graphics
  px = floor(max(M.MIN_PX, min(M.MAX_PX, px or 16)) + 0.5)
  if not M.ON then
    if fld and fld.font then return fld:font(px) end
    return g.getFont()
  end
  local fnt = M._fonts[px]
  if fnt then return fnt end
  local ok, made = pcall(g.newFont, px, "light")
  if not ok or not made then ok, made = pcall(g.newFont, px) end
  if not ok or not made then return (fld and fld.font and fld:font(px)) or g.getFont() end
  pcall(made.setFilter, made, "linear", "linear")
  M._fonts[px] = made
  M.stats.fonts = M.stats.fonts + 1
  return made
end

-- a font made elsewhere, made smooth (the prologue's card fonts)
function M.smoothed(fnt)
  if M.ON and fnt and fnt.setFilter then pcall(fnt.setFilter, fnt, "linear", "linear") end
  return fnt
end

-- text with a soft shadow + faint outline (sub-pixel x / y kept); c = { r, g, b }, a = alpha
function M.print(fnt, s, x, y, c, a, px)
  local g = love.graphics
  g.setFont(fnt)
  if M.SHADOW then
    local k = max(1, (px or fnt:getHeight()) / 22)
    g.setColor(0, 0, 0, 0.18 * a)
    g.print(s, x - 0.75 * k, y); g.print(s, x + 0.75 * k, y); g.print(s, x, y - 0.75 * k); g.print(s, x, y + 0.75 * k)
    g.setColor(0, 0, 0, 0.42 * a)
    g.print(s, x + 1.4 * k, y + 1.8 * k)
    g.setColor(0, 0, 0, 0.22 * a)
    g.print(s, x + 2.4 * k, y + 3 * k)
  end
  g.setColor(c[1], c[2], c[3], a)
  g.print(s, x, y)
end

-- a centred card: panel (rgba bg), text (c), optional gold rule; cx = centre x, y = panel top -> the panel's rect
function M.card(s, cx, y, px, a, slide, opts)
  opts = opts or {}
  local g = love.graphics
  local maxW = opts.maxW
  local fnt = M.font(px)
  local tw = fnt:getWidth(s)
  if maxW and tw > maxW and tw > 0 then px = px * maxW / tw; fnt = M.font(px); tw = fnt:getWidth(s) end
  local padX, padY = opts.padX or px * 0.85, opts.padY or px * 0.32
  local th = fnt:getHeight()
  local pw, ph = tw + padX * 2, th + padY * 2
  y = y + (slide or 0) * (opts.slidePx or px * 0.35)
  local x0 = cx - pw / 2
  local rad = opts.radius or max(4, px * 0.2)
  local bg = opts.bg or { 0, 0, 0, 0.55 }
  g.setColor(bg[1], bg[2], bg[3], bg[4] * a)
  g.rectangle("fill", x0, y, pw, ph, rad, rad)
  if opts.rule then
    local grow = opts.ruleK or 1
    local rw = (tw + padX) * grow
    local rc = opts.rule
    g.setColor(rc[1], rc[2], rc[3], (rc[4] or 1) * a)
    g.rectangle("fill", cx - rw / 2, y + padY + th + max(1, px * 0.06), rw, max(1.5, px * 0.05))
  end
  M.print(fnt, s, cx - tw / 2, y + padY, opts.color or { 1, 1, 1 }, a, px)
  return x0, y, pw, ph
end

-- ---- the scene title card (SpaceScene.title), screen space over the field's view L.view --------------------------------
function M.sceneTitle(T, L)
  if not (T and T.text and L and L.view) then return false end
  local v = L.view
  local a, slide = M.envelope(T.t or 0, T.d or 3.2)
  if a <= 0.002 then return true end
  local u = L.u or 1
  local px = 39 * u -- (the old card: 12 px x max(2, vh / 220) - the same size, rasterised at it)
  M.card(T.text, v.x + v.w / 2, v.y + v.h * 0.2 - px * 0.3, px, a, slide, {
    maxW = v.w * 0.86, rule = { 0.95, 0.85, 0.45, 1 }, ruleK = 0.35 + 0.65 * M.easeOut((T.t or 0) / 0.8),
    color = { 1, 1, 1 }, bg = { 0, 0, 0, 0.55 } })
  M.stats.titles = M.stats.titles + 1
  return true
end

-- the rocket's countdown (SpaceLook asks; drawn here in screen space). s = "T - n" / "LIFTOFF"
M.pending = nil
function M.countdownLater(txt)
  if not (M.ON and M.overlayLive) then return false end
  M.pending = { txt = tostring(txt), frame = M.frameNo or 0 }
  return true
end
function M.drawPending(L)
  local P = M.pending
  if not P then return end
  M.pending = nil
  if not (L and L.view) then return end
  local v, u = L.view, L.u or 1
  local px = 52 * u
  if P.txt ~= M._cdTxt then M._cdTxt, M._cdAge = P.txt, 0 end
  local pop = 1 - M.easeOut((M._cdAge or 0) / 0.25) -- each new number pops in
  M.card(P.txt, v.x + v.w / 2, v.y + v.h * 0.12 - px * 0.2, px * (1 + 0.12 * pop), 1, 0, {
    maxW = v.w * 0.8, color = { 1, 0.86, 0.35 }, bg = { 0, 0, 0, 0.6 }, radius = 8 * u })
  M.stats.countdowns = M.stats.countdowns + 1
end

-- SceneCam.drawOverlay calls this every field frame (screen space, after the 3D view is on screen)
function M.overlay(f, L, dt)
  M.frameNo = (M.frameNo or 0) + 1
  if M._cdAge then M._cdAge = M._cdAge + (dt or 1 / 60) end
  if not M.ON then M.pending = nil; return end
  local SS = package.loaded["src.colosseum.plus.space.SpaceScene"]
  if SS and SS.title then pcall(M.sceneTitle, SS.title, L) end
  pcall(M.drawPending, L)
end

-- does the scene title belong to us (SpaceScene.drawScreen then draws only the bars)?
function M.ownsSceneTitle() return M.ON and M.overlayLive end

-- ---- the road's banners (RoadPatch.drawHud) -> true when drawn here (the old blocks then skip) -------------------------
M._born = setmetatable({}, { __mode = "k" })
local function ageOf(tb, life)
  -- banners count t down from their life; one refreshed in place keeps its age
  local b = M._born[tb]
  if not b then b = max(tb.t or 0, life or 0); M._born[tb] = b -- (first seen: its true age from the life it was made with)
  elseif (tb.t or 0) > b then b = tb.t; M._born[tb] = b end -- (refreshed in place: a new card)
  return max(0, b - (tb.t or 0)), b
end

function M.roadBanners(st, f, w, h, u)
  if not M.ON then return false end
  local R = package.loaded["src.colosseum.plus.road.RoadPatch"]
  -- the road's title on arrival
  local tb = st.titleBanner
  if tb and tb.t > 0 and not st.banner then
    local age, life = ageOf(tb, R and R.TITLE_S or 3.5)
    local a, slide = M.envelope(age, life, 0.45, 0.9)
    if a > 0.002 then
      M.card(tb.text, w / 2, 60 * u, 24 * u, a, slide, { maxW = w * 0.9, padX = 20 * u, padY = 8 * u, radius = 6 * u,
        bg = { 0, 0, 0, 0.6 }, color = { 1, 0.95, 0.85 }, rule = { 0.95, 0.85, 0.45, 0.9 }, ruleK = 0.3 + 0.7 * M.easeOut(age / 0.7) })
      M.stats.banners = M.stats.banners + 1
    end
  end
  -- a road event's banner (the bike is being stopped)
  local eb = st.eventBanner
  if eb then
    local age, life = ageOf(eb, 3)
    local a, slide = M.envelope(age, life, 0.3, 0.8)
    if a > 0.002 then
      M.card(eb.title, w / 2, 110 * u, 26 * u, a, slide, { maxW = w * 0.9, padX = 24 * u, padY = 8 * u, radius = 6 * u,
        bg = { 0.35, 0.02, 0.02, 0.75 }, color = { 1, 0.85, 0.8 } })
      M.stats.banners = M.stats.banners + 1
    end
  end
  -- a stop's banner (its name, GET OFF)
  local b = st.banner
  if b then
    local age, life = ageOf(b, 4)
    local a, slide = M.envelope(age, life, 0.4, 0.8)
    if a > 0.002 then
      local name = b.stop and (b.stop.title or b.stop.id) or ""
      local s2 = st.mode == "ride" and (tostring(name) .. "   -   GET OFF: E / X") or tostring(name)
      M.card(s2, w / 2, 60 * u, 24 * u, a, slide, { maxW = w * 0.9, padX = 20 * u, padY = 8 * u, radius = 6 * u,
        bg = { 0, 0, 0, 0.6 }, color = { 1, 0.86, 0.45 } })
      M.stats.banners = M.stats.banners + 1
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

return M
