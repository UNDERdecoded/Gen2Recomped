-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE HP BOX OF A SHADOW POKeMON IN HYPER MODE (front round 3, user report 1),
-- on Battle19's HP box without editing it (STORY owns battle/*).
--
-- FROM CODE (start.dol):
--   * The box's data (0x801FE168 -> 0x8011FDC8, 0x30 bytes copied into the
--     window by its task 0x800129A8): +0x29 the Shadow kind - 0 when the
--     member's Shadow id (field 0xC2) is 0, 2 when the battle status 0x3E
--     (HYPER MODE) is set, else 1. (Battle19's "shadow" value already is this.)
--   * The element callback 0x80011EA4: the Shadow-only elements are 0x99,
--     0x9D, 0x9E (windows 0x45 / 0x46) and 0xA4, 0xA8, 0xA9 (0x47 / 0x48);
--     when +0x29 = 2, elements 0x9D / 0x9E and 0xA8 / 0xA9 (= Battle19's roles
--     "shadowBody" (sprite 11) and "shadowFrame" (sprite 10)) are not drawn
--     the plain way: 0x8001DACC(window, element, t) draws them with
--       - t = the window's frame counter (+0x06, +1 a frame in 0x800129A8,
--         modulo 1200) / 1200.0 (sdata2 r2 - 0x7F80): one cycle in 20 s;
--       - three TEV stages (0x800DC0D4 colour in, 0x800DC14C colour op):
--         stage 0 TEXC x RASC -> REG0 (alpha TEXA x RASA -> REG0), the
--         vertex colour (255, 64, 64, 255) (0x800D5CB8); stages 1 and 2:
--         SUBTRACT, clamped, C0 - TEXC x HALF into PREV, the texture of both
--         = 0x00EF1200 (registry id: file 0xEF of type 0x12 = common.fsys's
--         menu004, a 128 x 128 grey caustic picture); alpha = A0. Stage 2
--         writes PREV from C0 again, so the colour on screen is stage 2's:
--         C0 - 0.5 x menu004(uv2) (stage 1's result is overwritten - the
--         code as it is);
--       - texture coordinates: tex0 the sprite's rectangle over its atlas
--         (element +0x5C.. / the atlas size), tex1 = tex0 + (t, t), tex2 =
--         tex0 + (1 - t, t) - the picture slides diagonally across the red
--         box once every 20 s.
--     So in Hyper Mode the purple Shadow box turns RED (green and blue x
--     64 / 255) with a dark caustic pattern drifting over it.
--   * The same draw serves the party panel's Shadow rows (0x80019F6C, its
--     own counter r13 - 0x6518 modulo 1000 / 1000.0): front round 4's
--     front/Party4 draws them through M.hyperRect.
--   * When the box is opened (0x80265598(battler, slot, real)): the battle
--     intro (0x8020CA98) and the switch-in animation (0x8021F458) pass
--     real = 0 for a battler not of the player's side (0x80204A10), which
--     forces +0x29 = 0: a FOE's Shadow POKeMON comes out with the PLAIN box;
--     any later refresh (the reveal's sequence phase 1 0x802084DC, the HP /
--     status / move updates - 50 calls with real = 1) shows the Shadow box.
--     The port: a foe's Shadow box is plain from its send-out until the
--     reveal's look or the first event about that POKeMON (RECONSTRUCTED
--     mapping of "a refresh" onto the port's events).
--   * Hyper Mode's box follows the battle's "hyper20" events (on / off), as
--     the game refreshes the box at the Hyper Mode line (0x8022EFF8).

local M = {}
M.stats = { hyperDraws = 0, plainFoe = 0, shaderErr = nil }
M.OFF = false
M.PERIOD = 1200        -- frames (0x800129A8: modulo 0x4B0; sdata2 1200.0)
M.TINT = { 1, 64 / 255, 64 / 255 } -- the vertex colour (255, 64, 64)
M.NOISE = "menu004"    -- registry id 0x00EF1200 (file 0xEF, type 0x12)
M.HALF = 0.5           -- GX_CC_HALF
M.CLOSED_GAP = math.huge -- the counter runs from the box's first draw in the battle (the HUD hides during shots, the window task keeps counting)
M.ROLES = { shadowBody = true, shadowFrame = true }

local SHADER_SRC = [[
uniform Image noise;
uniform vec2 off2;
uniform vec3 tint;
uniform float halfk;
vec4 effect(vec4 vcolor, Image tex, vec2 tc, vec2 sc) {
  vec4 s = Texel(tex, tc);
  vec3 c0 = s.rgb * tint;
  vec3 n = Texel(noise, tc + off2).rgb;
  vec3 c = clamp(c0 - halfk * n, 0.0, 1.0);
  return vec4(c, s.a * vcolor.a);
}
]]

-- pure: the counter's fraction for a frame count (0x800129A8 / 0x80012110)
function M.phase(frames)
  frames = math.floor(frames or 0)
  return (frames % M.PERIOD) / M.PERIOD
end

-- pure: tex2's offset (0x8001DACC: (1 - t, t))
function M.offset(t) return 1 - t, t end

-- pure: one texel of the hyper draw (rgb 0..1, noise 0..1)
function M.texel(r, g, b, n)
  local function c(v) return math.max(0, math.min(1, v)) end
  return c(r * M.TINT[1] - M.HALF * n), c(g * M.TINT[2] - M.HALF * n), c(b * M.TINT[3] - M.HALF * n)
end

-- pure: the box's Shadow kind as the game shows it (0 plain, 1 Shadow, 2 Hyper Mode)
function M.kind(m, foe)
  if not (m and (m.shadowId or m.shadow)) then return 0 end
  if foe and not m.front3Shown then return 0 end
  local h = m.front3Hyper
  if h == nil then h = m.hyper and true or false end
  return h and 2 or 1
end

local shader
local function getShader()
  if shader ~= nil then return shader or nil end
  local ok, s = pcall(love.graphics.newShader, SHADER_SRC)
  shader = ok and s or false
  if not ok then M.stats.shaderErr = tostring(s) end
  return shader or nil
end

-- front4: one rectangle drawn the Hyper Mode way (0x8001DACC) at phase t - the party page's Shadow rows
-- (front/Party4) use it with their own counter
function M.hyperRect(ui, tex, sx, sy, sw, sh, x, y, w, h, t)
  local sh0 = getShader()
  local noise = sh0 and ui:texImage(M.NOISE)
  if not noise then return ui:drawRect(tex, sx, sy, sw, sh, x, y, w, h) end
  pcall(noise.setWrap, noise, "repeat", "repeat")
  local u, v = M.offset(t or 0)
  local g = love.graphics
  local old = g.getShader()
  g.setShader(sh0)
  pcall(sh0.send, sh0, "noise", noise)
  pcall(sh0.send, sh0, "off2", { u, v })
  pcall(sh0.send, sh0, "tint", M.TINT)
  pcall(sh0.send, sh0, "halfk", M.HALF)
  local ok, r = pcall(ui.drawRect, ui, tex, sx, sy, sw, sh, x, y, w, h)
  g.setShader(old)
  M.stats.hyperRects = (M.stats.hyperRects or 0) + 1
  if not ok then error(r, 0) end
  return r
end

-- the window's frame counter: from when the box was (re)opened (not drawn for a while = closed)
local clocks = setmetatable({}, { __mode = "k" })
local function frameCount(app, id)
  local now = love.timer.getTime()
  local per = clocks[app]
  if not per then per = {}; clocks[app] = per end
  local c = per[id]
  if not c or now - c.last > M.CLOSED_GAP then c = { t0 = now, last = now }; per[id] = c end
  c.last = now
  return (now - c.t0) * 60
end

function M.install()
  if M._installed then return end
  local okB, B19 = pcall(require, "src.colosseum.battle.Battle19")
  local okG, G = pcall(require, "src.colosseum.field.GameUi")
  if not (okB and type(B19) == "table" and B19.hpBox and B19.visible and okG and G and G.drawRect) then return end
  M._installed = true
  -- the box being drawn
  local oBox = B19.hpBox
  B19.hpBox = function(self, W, ui, id, m, foe)
    if M.OFF then return oBox(self, W, ui, id, m, foe) end
    local prev = M.cur
    M.cur = { app = self, id = id, m = m, foe = foe, ui = ui, frames = frameCount(self, id) }
    local ok, r = pcall(oBox, self, W, ui, id, m, foe)
    M.cur = prev
    M.pending = nil
    if not ok then error(r, 0) end
    return r
  end
  -- which elements show, with the game's kind; the next drawRect of a Hyper Mode body / frame is the hyper draw
  local oVis = B19.visible
  B19.visible = function(role, shadow, foe)
    local c = M.cur
    if M.OFF or not c then return oVis(role, shadow, foe) end
    -- the box's Hyper Mode as first shown (the rules run a turn ahead of its events)
    if c.m and c.m.front3Hyper == nil then c.m.front3Hyper = c.m.hyper and true or false end
    local k = M.kind(c.m, c.foe)
    if shadow ~= 0 and k == 0 then M.stats.plainFoe = M.stats.plainFoe + 1 end
    local r = oVis(role, (shadow ~= 0) and k or shadow, foe)
    M.pending = (r and k == 2 and M.ROLES[role]) and role or nil
    return r
  end
  local oRect = G.drawRect
  G.drawRect = function(ui, tex, sx, sy, sw, sh, x, y, w, h)
    local role = M.pending
    if not role then return oRect(ui, tex, sx, sy, sw, sh, x, y, w, h) end
    M.pending = nil
    local sh0 = getShader()
    local noise = sh0 and ui:texImage(M.NOISE)
    if not noise then return oRect(ui, tex, sx, sy, sw, sh, x, y, w, h) end
    pcall(noise.setWrap, noise, "repeat", "repeat")
    local c = M.cur
    local t = M.phase(c and c.frames or frameCount(ui, 0))
    local u, v = M.offset(t)
    local g = love.graphics
    local old = g.getShader()
    g.setShader(sh0)
    pcall(sh0.send, sh0, "noise", noise)
    pcall(sh0.send, sh0, "off2", { u, v })
    pcall(sh0.send, sh0, "tint", M.TINT)
    pcall(sh0.send, sh0, "halfk", M.HALF)
    local ok, r = pcall(oRect, ui, tex, sx, sy, sw, sh, x, y, w, h)
    g.setShader(old)
    M.stats.hyperDraws = M.stats.hyperDraws + 1
    M.lastT = t
    if not ok then error(r, 0) end
    return r
  end
  -- the box's refreshes, from the battle's events (the event being shown)
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  if okA and type(BA) == "table" and BA.next then
    local oNext = BA.next
    BA.next = function(self, ...)
      local r = oNext(self, ...)
      local e = self.cur
      local m = e and e.mon
      if m and not M.OFF then
        if e.t == "switch" and e.side == 2 then m.front3Shown = false
        elseif e.t == "hyper20" then m.front3Hyper = e.on and true or false; m.front3Shown = true
        else m.front3Shown = true end
      end
      return r
    end
  end
end

return M
