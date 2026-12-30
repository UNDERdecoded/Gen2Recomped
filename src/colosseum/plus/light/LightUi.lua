-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LIGHT round 1: THE LIGHT IN THE MENUS (COLOSSEUM_PLUS.md 5 / 7.2), drawn with the game's own art
-- (the player's disc windows, read at run time; nothing copied):
--   * the SUMMARY's INFO page of a non-Shadow member: the GLOW gauge - the heart gauge's own frame and fill
--     sprites (window 0x55's frame, sprite 278: Summary45's pieces) in white toward LIGHT, then gold toward
--     RADIANT - with a "GLOW" label and the tier mark (LIGHT / RADIANT) in the game's font;
--   * the PARTY list: a gold glow and the tier letter by a LIGHT / RADIANT member's row;
--   * the P*DA JOURNAL's LIGHT tab: every party member's tier, Glow and what the next tier still needs; the
--     ritual's power; the party's sealed hearts.
-- + runs only (the wrappers do nothing while no + run is active / no member has a Light record).

local Rules = require("src.colosseum.plus.light.LightRules")

local M = {}
M.stats = { gauges = 0, marks = 0, journal = 0 }
-- the gauge's place on window 0x54 (640 x 480 menu space): under the stat column's last line (RECONSTRUCTED:
-- the game has no Glow gauge; its frame is window 0x55's heart frame, placed where 0x54 has room)
M.GAUGE = { x = 84, y = 395, w = 128, h = 12, labelGap = 6 } -- the left panel under ITEM (empty on 0x54)
-- LIGHT r2: the tier mark sits on the model panel's header strip, right of the four markings (circle, square,
-- triangle, heart: they end at x ~112), right-aligned to the strip's end - round 1 had it at y 262 over the ITEM row
-- (li1_h02_summary_radiant.png). It is scaled to fit the strip's free part (IRIDESCENT is the longest word).
M.MARK = { right = 206, cy = 100, left = 120, scale = 0.8 }
M.FRAME_SIZE = { 195, 14 }
M.PARTY_MARK = { 26, 27 } -- the face picture's centre from the row's corner (menu space)
M.FILL_SPRITE = 278
M.SHADOW_INFO = 0x55
M.GOLD = { 1, 0.80, 0.30, 1 }
M.WHITE = { 1, 1, 1, 1 }
M.SHADOW = { 0, 0, 0, 0.6 }

local function active()
  local ok, Save = pcall(require, "src.colosseum.plus.PlusSave")
  return ok and Save.activeDir() ~= nil
end
local function unlocked()
  local LF = package.loaded["src.colosseum.plus.light.LightField"]
  return LF and LF.session and LF.unlocked(LF.session.store) or false
end

-- the frame element of window 0x55 (195 x 14) and the five segment boxes (Summary45.SEGMENTS)
local function pieces(W)
  local doc = W.doc
  local win = doc.windows[M.SHADOW_INFO]
  if not win then return nil end
  local frame
  for _, el in ipairs(W:elements(M.SHADOW_INFO)) do
    local e = el.e
    if e.s and e.s > 0 and e.w == M.FRAME_SIZE[1] and e.h == M.FRAME_SIZE[2] then frame = e end
  end
  local segs = {}
  local S45 = require("src.colosseum.field.Summary45")
  for k, idx in ipairs(S45.SEGMENTS) do segs[k] = doc.elements[idx] end
  return { frame = frame, segs = segs, win = win }
end

function M.drawGauge(bag, W, ui, m)
  local P = pieces(W)
  if not P or not P.frame then return false end
  local G = M.GAUGE
  local gg = Rules.gauge(m)
  local tier = Rules.tier(m)
  local tex = W:windowTexture(M.SHADOW_INFO)
  -- the frame (moved to the gauge's place: the segments keep their offsets from it)
  local fx, fy = G.x, G.y
  local fs = P.frame
  local sx, sy = G.w / fs.w, G.h / fs.h
  local ftex, fsp = W:sprite(fs.s, tex)
  love.graphics.setColor(1, 1, 1, 1)
  if ftex and fsp then ui:drawRect(ftex, fsp.x, fsp.y, fsp.w, fsp.h, fx, fy, G.w, G.h) end
  -- the fill: the heart gauge's five boxes (their places on the frame), lit white toward LIGHT, gold toward
  -- RADIANT (the disc's fill sprite is violet: the Light fill is drawn in its own colours)
  local col = gg.gold and M.GOLD or M.WHITE
  local tnow = love.timer.getTime()
  local Fx = require("src.colosseum.plus.light.LightFx")
  local pulse = tier >= 1 and (0.85 + 0.15 * math.sin(love.timer.getTime() * 3)) or 1
  local lit = gg.full and 5 or gg.bars
  for k, e in ipairs(P.segs) do
    if e then
      local w = 0
      if k <= lit then w = e.w elseif k == lit + 1 and not gg.full then w = math.floor(e.w * gg.part) end
      local x, y, h = fx + (e.x - fs.x) * sx, fy + (e.y - fs.y) * sy, e.h * sy
      love.graphics.setColor(0, 0, 0, 0.35)
      love.graphics.rectangle("fill", x, y, e.w * sx, h)
      if w > 0 then
        if gg.rainbow then
          -- LIGHT r2: IRIDESCENT - each box a slice of a sliding opal gradient (8 strips per box)
          local n = 8
          for j = 0, n - 1 do
            local r, g2, b2 = Fx.opal((k - 1 + j / n) / 5 - tnow * 0.15, 0.75)
            love.graphics.setColor(r * pulse, g2 * pulse, b2 * pulse, 1)
            love.graphics.rectangle("fill", x + w * sx * j / n, y, w * sx / n + 0.5, h)
          end
        else
          love.graphics.setColor(col[1] * pulse, col[2] * pulse, col[3] * pulse, 1)
          love.graphics.rectangle("fill", x, y, w * sx, h)
        end
        love.graphics.setColor(1, 1, 1, 0.35)
        love.graphics.rectangle("fill", x, y, w * sx, math.max(1, h * 0.35))
      end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  fs = { w = G.w, h = G.h }
  -- the label left of the frame and the tier mark above it
  local th = ui:lineHeight(1)
  local lab = "GLOW"
  local lw = ui:textWidth(1, lab) or 40
  local labCol = gg.rainbow and { Fx.opal(-tnow * 0.15, 0.6) } or (gg.gold and M.GOLD or M.WHITE)
  if gg.rainbow then labCol[4] = 1 end
  ui:text(1, lab, fx - lw - G.labelGap, fy + (fs.h - th) / 2, { color = labCol, shadow = M.SHADOW })
  if tier >= 1 then M.drawMark(ui, tier, tnow) end
  M.stats.gauges = M.stats.gauges + 1
  return true
end

-- the tier mark on the summary (LIGHT r2: on the model panel's header strip, nothing under it)
function M.drawMark(ui, tier, tnow)
  local Fx = require("src.colosseum.plus.light.LightFx")
  local K = M.MARK
  local mark = require("src.colosseum.plus.light.LightRules").tierName(math.min(3, tier)) or "LIGHT"
  local mw0 = ui:textWidth(1, mark) or 60
  local sc = math.min(K.scale, (K.right - K.left) / math.max(1, mw0))
  local mw, th = mw0 * sc, ui:lineHeight(1) * sc
  local x, y = K.right - mw, K.cy - th / 2
  M.stats.markRect = { x, y, mw, th }
  -- a soft glow behind the word
  local im = Fx.image()
  love.graphics.setBlendMode("add", "alphamultiply")
  if tier >= 3 then
    for j = 0, 2 do
      local r, g, b = Fx.opal(j / 3 - tnow * 0.2, 0.8)
      love.graphics.setColor(r, g, b, 0.28)
      love.graphics.draw(im, x + mw * (0.2 + 0.3 * j), y + th / 2, 0, mw * 0.6 / 64, th * 1.6 / 64, 32, 32)
    end
  else
    love.graphics.setColor(1, 0.82, 0.38, tier >= 2 and 0.35 or 0.22)
    love.graphics.draw(im, x + mw / 2, y + th / 2, 0, mw * 1.3 / 64, th * 1.6 / 64, 32, 32)
  end
  love.graphics.setBlendMode("alpha")
  if tier >= 3 then
    -- each letter its own hue, sliding
    local px = x
    for i = 1, #mark do
      local ch = mark:sub(i, i)
      local r, g, b = Fx.opal(i / #mark * 0.8 - tnow * 0.2, 0.7)
      ui:text(1, ch, px, y, { color = { r, g, b, 1 }, shadow = M.SHADOW, scale = sc })
      px = px + (ui:textWidth(1, ch) or 10) * sc
    end
  else
    ui:text(1, mark, x, y, { color = M.GOLD, shadow = M.SHADOW, scale = sc })
  end
  M.stats.marks = M.stats.marks + 1
end

-- the party rows: a gold glow + the tier letter at the row's right end
function M.drawParty(bag, L)
  local u = bag.ui
  if not (u and u.kind == "party") then return end
  local W = require("src.colosseum.field.GameWindows").get(bag.f)
  local ui = require("src.colosseum.field.GameUi").get(bag.f)
  if not (W and ui) then return end
  local party = bag:party()
  local PW = require("src.colosseum.field.FieldPartyWindows")
  local rows = PW.layout(W, #party)
  local any = false
  for i, m in ipairs(party) do if Rules.tier(m) >= 1 then any = true end end
  if not any then return end
  ui:begin(L)
  local im = require("src.colosseum.plus.light.LightFx").image()
  local t = love.timer.getTime()
  for i, m in ipairs(party) do
    local r = rows[i]
    local tier = Rules.tier(m)
    if r and tier >= 1 then
      local cx, cy = r.x + M.PARTY_MARK[1], r.y + M.PARTY_MARK[2] -- on the POKeMON's face picture
      M.stats.lastRow = ("%d,%d,%d,%d"):format(r.x, r.y, r.w, r.h)
      local pulse = 0.6 + 0.4 * math.sin(t * 3 + i)
      love.graphics.setBlendMode("add", "alphamultiply")
      local Fx = require("src.colosseum.plus.light.LightFx")
      if tier >= 3 then
        -- LIGHT r2: IRIDESCENT - three hue lobes turning round the face picture
        for j = 0, 2 do
          local a = j / 3 * math.pi * 2 + t * 1.2
          local r, g, b = Fx.opal(j / 3 + t * 0.15, 0.8)
          love.graphics.setColor(r, g, b, 0.6 * pulse + 0.2)
          love.graphics.draw(im, cx + math.cos(a) * 8, cy + math.sin(a) * 8, 0, 48 / 64, 48 / 64, 32, 32)
        end
      else
        love.graphics.setColor(1, 0.82, 0.38, (tier >= 2 and 0.85 or 0.6) * pulse)
        love.graphics.draw(im, cx, cy, 0, 64 / 64, 64 / 64, 32, 32)
      end
      love.graphics.setBlendMode("alpha")
      local s = tier >= 3 and "I" or (tier >= 2 and "R" or "L")
      local w = ui:textWidth(1, s) or 10
      local col = M.GOLD
      if tier >= 3 then local r, g, b = Fx.opal(t * 0.2, 0.6); col = { r, g, b, 1 } end
      ui:text(1, s, cx + 16 - w / 2, cy + 8, { color = col, shadow = { 0, 0, 0, 0.9 } })
      M.stats.marks = M.stats.marks + 1
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  ui:finish()
end

-- ---- the journal's LIGHT tab --------------------------------------------------------------------
function M.journalLines(store, party)
  local D = Rules.data()
  local out = {}
  local LF = require("src.colosseum.plus.light.LightField")
  if not LF.unlocked(store) then
    out[#out + 1] = { kind = "note", text = require("src.colosseum.PlayerName").fix("Rui says some POKeMON shine after they are purified... Ask in Agate.") }
    out[#out + 1] = { kind = "note", text = "(Glow starts with the chapter THE FIRST GLOW.)" }
    return out
  end
  for _, m in ipairs(party or {}) do
    if Rules.isShadow(m) then
      local seal = Rules.sealOf(m, (function() local ok, PS = pcall(require, "src.colosseum.plus.PlusShadow"); return ok and PS.roster() or nil end)())
      out[#out + 1] = { kind = "shadow", text = ("%s  SHADOW%s"):format(tostring(m.name), seal and "  - SEALED HEART" or "") }
    elseif Rules.eligible(m) then
      local L = Rules.rec(m)
      local tier = L and L.tier or 0
      local g = L and L.glow or 0
      local tname = Rules.tierName(tier) or ""
      out[#out + 1] = { kind = "mon", mon = m, tier = tier, text = ("%s  %s"):format(tostring(m.name), tname), glow = g }
      local nx = Rules.next(m, D)
      if nx then
        local parts = {}
        if nx.tier == 1 then
          if nx.glow > 0 then parts[#parts + 1] = ("%d Glow"):format(nx.glow) end
          if nx.friendship > 0 then parts[#parts + 1] = "more friendship" end
        elseif nx.tier == 2 then
          if nx.glow > 0 then parts[#parts + 1] = ("%d Glow"):format(nx.glow) end
          if nx.wins > 0 then parts[#parts + 1] = ("%d wins"):format(nx.wins) end
          if nx.trial then parts[#parts + 1] = "the RADIANT trial" end
        else
          -- LIGHT r2: toward IRIDESCENT
          if nx.glow > 0 then parts[#parts + 1] = ("%d Glow"):format(nx.glow) end
          if nx.wins > 0 then parts[#parts + 1] = ("%d wins"):format(nx.wins) end
          if (nx.shadows or 0) > 0 then parts[#parts + 1] = ("%d Shadows saved"):format(nx.shadows) end
          if nx.trial then parts[#parts + 1] = "the PRISM" end
        end
        out[#out + 1] = { kind = "need", text = (#parts > 0 and ("  next: " .. table.concat(parts, ", ")) or "  ready!") }
      end
    end
  end
  local p = Rules.partyPower(party)
  out[#out + 1] = { kind = "note", text = ("LIGHT RITUAL: %s (RADIANT %d, LIGHT %d)"):format(
    (p.radiant >= D.ritual.radiant or p.light >= D.ritual.light) and "ready" or "needs 1 RADIANT or 3 LIGHT", p.radiant, p.light) }
  return out
end

function M.drawJournal(session, f, ui, a, th)
  local shop = f and f.scripts and f.scripts.shop
  local party = shop and shop.st and shop.st.party or {}
  local lines = M.journalLines(session.store, party)
  local GOLD, WHITE, DIM, VIOLET = { 1, 0.82, 0.35, a }, { 1, 1, 1, a }, { 0.65, 0.75, 0.68, a }, { 0.78, 0.55, 0.95, a }
  local y = 150
  local im = require("src.colosseum.plus.light.LightFx").image()
  for _, l in ipairs(lines) do
    if y > 420 then break end
    if l.kind == "mon" then
      local tc = l.tier >= 1 and GOLD or WHITE
      if l.tier >= 3 then local r, g, b = require("src.colosseum.plus.light.LightFx").opal(love.timer.getTime() * 0.2, 0.6); tc = { r, g, b, a } end
      ui:text(1, l.text, 42, y, { color = tc })
      -- a 10-step bar (5 toward LIGHT, 5 gold toward RADIANT)
      local gg = Rules.gauge(l.mon)
      local bx, bw, bh = 330, 220, 10
      love.graphics.setColor(0, 0, 0, 0.5 * a); love.graphics.rectangle("fill", bx, y + 4, bw, bh)
      local D = Rules.data()
      local fl = math.min(1, l.glow / D.tiers.light.glow)
      love.graphics.setColor(1, 1, 1, 0.9 * a); love.graphics.rectangle("fill", bx, y + 4, math.floor(bw / 2 * fl), bh)
      if l.glow > D.tiers.light.glow then
        local f2 = math.min(1, (l.glow - D.tiers.light.glow) / (D.tiers.radiant.glow - D.tiers.light.glow))
        love.graphics.setColor(1, 0.8, 0.3, a); love.graphics.rectangle("fill", bx + bw / 2, y + 4, math.floor(bw / 2 * f2), bh)
      end
      love.graphics.setColor(1, 1, 1, 0.6 * a); love.graphics.rectangle("line", bx, y + 4, bw, bh); love.graphics.line(bx + bw / 2, y + 4, bx + bw / 2, y + 4 + bh)
      if l.tier >= 1 then
        love.graphics.setBlendMode("add", "alphamultiply")
        if l.tier >= 3 then
          -- LIGHT r2: IRIDESCENT's journal mark - an opal triple glow, and the bar's gold half washed in opal
          local Fx = require("src.colosseum.plus.light.LightFx")
          for j = 0, 2 do
            local r, g, b = Fx.opal(j / 3 + love.timer.getTime() * 0.2, 0.8)
            love.graphics.setColor(r, g, b, 0.5 * a)
            love.graphics.draw(im, 30 + (j - 1) * 5, y + th / 2, 0, 22 / 64, 22 / 64, 32, 32)
          end
          for j = 0, 15 do
            local r, g, b = Fx.opal(j / 16 - love.timer.getTime() * 0.15, 0.75)
            love.graphics.setColor(r, g, b, 0.55 * a)
            love.graphics.rectangle("fill", bx + bw / 2 + j * bw / 32, y + 4, bw / 32 + 0.5, bh)
          end
        else
          love.graphics.setColor(1, 0.82, 0.38, 0.5 * a)
          love.graphics.draw(im, 30, y + th / 2, 0, 28 / 64, 28 / 64, 32, 32)
        end
        love.graphics.setBlendMode("alpha")
      end
      ui:text(1, tostring(l.glow), bx + bw + 8, y, { color = DIM })
      y = y + th + 2
    elseif l.kind == "need" then
      ui:text(1, l.text, 42, y, { color = DIM }); y = y + th + 6
    elseif l.kind == "shadow" then
      ui:text(1, l.text, 42, y, { color = VIOLET }); y = y + th + 6
    else
      y = y + 4
      for _, s in ipairs(ui:wrap(1, l.text, 560) or { l.text }) do ui:text(1, s, 42, y, { color = DIM }); y = y + th + 2 end
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  ui:text(1, "Left/Right tab   B back", 42, 440, { color = DIM })
  M.stats.journal = M.stats.journal + 1
  return true
end

-- ---- install ------------------------------------------------------------------------------------
function M.install()
  if M.installed then return end
  local okP, PA = pcall(require, "src.colosseum.field.FieldPartyActions")
  local okB, B = pcall(require, "src.colosseum.field.FieldBag")
  if not (okP and okB and type(B) == "table" and B.draw) then return end
  pcall(function() require("src.colosseum.field.Summary45").install() end) -- (its wrapper first: ours is outermost)
  M.installed = true
  local oExtra = PA.extra
  PA.extra = function(bag, W, ui, u, put, m, L, vb)
    local r = oExtra and oExtra(bag, W, ui, u, put, m, L, vb)
    if active() and u and u.page == PA.INFO and vb and m and Rules.eligible(m) and (unlocked() or Rules.rec(m)) then
      pcall(M.drawGauge, bag, W, ui, m)
    end
    return r
  end
  local oDraw = B.draw
  B.draw = function(self, L, ...)
    local r = oDraw(self, L, ...)
    if active() and self.ui and self.ui.kind == "party" then pcall(M.drawParty, self, L) end
    return r
  end
end

return M
