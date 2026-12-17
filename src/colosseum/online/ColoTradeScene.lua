-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE DISC'S TRADE SEQUENCE (online round 4).
--
-- Colosseum's own trade (its GBA trade, pokemonchange_menu.fsys) is a 3D
-- scene: `poke_exchange_dat`, a scene DAT with a 12-joint skeleton and one
-- 240-frame clip (the tube the POKeMON travel through), filmed by its own
-- camera `cam_poke_exchange_dat` (240 frames), with the trade menu's lines
-- (p_exchange: "Start trading! ...", "Bye-bye, ...!", "... was traded to
-- ..."). ColoImport4 puts the scene into the cache as a skinned model (the
-- clip comes with it); the camera is one of the event cameras (EventCamera).
--
-- Played here at the end of a link trade (both machines, after the escrow
-- commit): the scene's clip and camera at 60 frames a second, the lines in
-- the game's window. RECONSTRUCTED: the scene's rate (60 Hz, not the event
-- cameras' 0.5), where the two POKeMON show (the summary's own picture of
-- each, going down the tube in the first half, the other coming up in the
-- second: the menu's code that places them was not read).
-- Round 7: the scene's particle bank (poke_exchange_gpt, the story's
-- Round41Import, cacheVersion 41) RUNS on Ps35 (its generators, programs,
-- motion, colours, sizes, textures: from the disc). RECONSTRUCTED: which
-- generators start when (every root generator at the scene's start and again
-- at its half, the second POKeMON's trip), placed at the scene's origin,
-- drawn over the scene without a depth test (as the bike's dust).
-- No game data in this file (message ids are format constants).

local T = {}
T.__index = T

T.FPS = 60
T.LINES = { start = 17366, bye = 17368, done = 17370 }
T.TEXT_FILE = "p_exchange"
T.HOLD = 1.2 -- seconds the last line stays before A closes it
T.PS_NEAR = 8 -- round 7: particles nearer the camera than this (scene units) are not drawn (RECONSTRUCTED)

local function now() return love.timer.getTime() end

-- the round-4 cache's trade record { scene = rec, camera = name } (memoised per field)
function T.record(f)
  if not f then return nil end
  if f._coloTrade4 ~= nil then return f._coloTrade4 or nil end
  local ok, d = pcall(f.cache.loadLua, f.cache, require("src.colosseum.online.ColoImport4").PATH)
  local tr = ok and type(d) == "table" and d.trade
  f._coloTrade4 = (type(tr) == "table" and type(tr.scene) == "table" and tr.scene.file) and tr or false
  return f._coloTrade4 or nil
end

-- the camera by name among the event cameras
function T.camera(f, name)
  local okC, cams = pcall(function() return require("src.colosseum.field.FieldEventCam").cameras(f) end)
  if not (okC and cams) then return nil end
  for _, c in pairs(cams) do if type(c) == "table" and c.name == name then return c end end
  return nil
end

-- a trade line with its names filled: \1 2 / 3 = the POKeMON (mine / theirs),
-- \1 + = this player, \1 M = the partner; \1\0 a line break (pure)
function T.fill(raw, vars)
  if type(raw) ~= "string" then return nil end
  vars = vars or {}
  local s = raw:gsub("\1([%z\2\3])", function(c) return c == "\0" and "\n" or "\n" end)
  s = s:gsub("\1(.)", function(c) return vars[c] or "" end)
  s = s:gsub("[%z\2-\9\11-\31]", ""):gsub("\n+$", ""):gsub("^\n+", "")
  return s
end

function T.available(f)
  local tr = T.record(f)
  return tr ~= nil and T.camera(f, tr.camera) ~= nil
end

-- co = ColoOnline, link = the finished ColoLink (traded = { gave, got })
function T.new(co, link)
  local f = co:field()
  local tr = T.record(f)
  if not tr then return nil end
  local cam = T.camera(f, tr.camera)
  local A = require("src.colosseum.field.FieldActor")
  local okM, m = pcall(A.model, f, tr.scene)
  if not (cam and okM and m and m.mesh) then return nil end
  local self = setmetatable({ co = co, f = f, link = link, cam = cam, model = m, t0 = now(), frame = 0 }, T)
  self.actor = A.new(m, nil, 0, 0, 0, 0)
  self.actor.clip = A.clip(m, 1)
  self.frames = math.max(self.actor.clip and self.actor.clip.frames or 0, cam.frames or 0, 1)
  local got, gave = link.traded and link.traded.got, link.traded and link.traded.gave
  self.vars = { ["2"] = tostring(gave and gave.name or "?"), ["3"] = tostring(got and got.name or "?"),
                -- round 5: "+" is the receiver of the POKeMON named by 2 (the other player), "M" this
                -- player ("ESPEON was traded to SOLO" read backwards in round 4's shots)
                ["+"] = tostring(link.peerName or "?"), ["M"] = tostring(link.name or "?") }
  self.pics = { gave = gave, got = got }
  local okP, ps = pcall(T.particles, f)
  self.ps = okP and ps or nil
  if self.ps then self:startParticles() end
  return self
end

-- round 7: the particle system of the scene (nil when the cache has no bank)
function T.particles(f)
  local okR, doc = pcall(function()
    local R41 = require("src.colosseum.Round41Import")
    return f.cache:loadLua(R41.PATH)
  end)
  local tr = okR and type(doc) == "table" and doc.trade
  if not (type(tr) == "table" and tr.file and tr.groups) then return nil end
  local bank = require("src.colosseum.battle.Ps35Battle").bankOf(f, tr.file)
  if not (bank and bank.scan) then return nil end
  local Ps = require("src.colosseum.Ps35")
  local sys = Ps.new(bank)
  return { sys = sys, groups = tr.groups, roots = bank.scan.roots or { 0 }, done = 0, starts = 0 }
end

function T:startParticles()
  local e = self.ps
  if not e then return end
  for _, i in ipairs(e.roots) do pcall(e.sys.generator, e.sys, i, 0, 0, 0) end
  e.starts = e.starts + 1
end

function T:duration() return self.frames / T.FPS end
function T:finished() return now() - self.t0 >= self:duration() + T.HOLD end

function T:line(key)
  local raw = self.co.discLineRaw and self.co:discLineRaw(T.LINES[key], T.TEXT_FILE)
  return T.fill(raw, self.vars)
end

-- the summary's own picture of a member (FieldSummary17), or nil
local function picture(f, m, w, h, holder)
  if not m then return nil end
  local okS, S = pcall(require, "src.colosseum.field.FieldSummary17")
  if not okS then return nil end
  holder.bag = holder.bag or { f = f }
  local ok, st = pcall(S.view, holder.bag, m)
  if not (ok and st and st.model and st.cam) then return nil end
  local okr, cv = pcall(S.render, st, w, h)
  return okr and cv or nil
end

function T:draw(ctx)
  local g = love.graphics
  local U = require("src.ui.online.colosseum.ColoUi")
  local MM = require("src.colosseum.render.ModelMesh")
  local EC = require("src.colosseum.EventCamera")
  local t = now() - self.t0
  local frame = math.min(self.frames, t * T.FPS)
  self.frame = frame
  local v = ctx.L.view
  local cw, ch = math.max(16, math.floor(v.w)), math.max(16, math.floor(v.h))
  if not self.canvas or self.canvas:getWidth() ~= cw or self.canvas:getHeight() ~= ch then
    self.canvas = g.newCanvas(cw, ch, { dpiscale = 1 })
  end
  local ex, ey, ez, ax, ay, az, fov = EC.at(self.cam, frame)
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  local proj = MM.perspective(math.rad(fov), cw / ch, self.cam.near or 0.1, 1000)
  local a = self.actor
  a.frame = math.min(frame, (a.clip and a.clip.frames or 1) - 0.001)
  local t0 = love.timer.getTime()
  g.push("all")
  g.origin()
  g.setScissor()
  g.setCanvas({ self.canvas, depth = true })
  g.clear(0.02, 0.03, 0.06, 1, true, 1)
  g.setColor(1, 1, 1, 1)
  local vp = MM.mul4(proj, view)
  pcall(a.draw, a, vp, view, { flipY = -1, texMatrix = true })
  -- round 7: the bank's particles (Ps35), stepped at 60 a second with the scene
  if self.ps then
    local e = self.ps
    if e.starts < 2 and frame >= self.frames / 2 then self:startParticles() end
    local want = math.floor(frame)
    for _ = e.done + 1, math.min(want, e.done + 8) do pcall(e.sys.update, e.sys) end
    e.done = math.max(e.done, math.min(want, e.done + 8))
    local ui = require("src.colosseum.field.GameUi").get(self.f)
    if ui then
      local function project(x, y, z)
        local cx = vp[1] * x + vp[2] * y + vp[3] * z + vp[4]
        local cy = vp[5] * x + vp[6] * y + vp[7] * z + vp[8]
        local w = vp[13] * x + vp[14] * y + vp[15] * z + vp[16]
        -- (particles passing the lens are left out: at the eye they fill the screen white)
        if w <= T.PS_NEAR then return nil end
        return (cx / w * 0.5 + 0.5) * cw, (0.5 + cy / w * 0.5) * ch, w
      end
      g.setDepthMode()
      local okD = pcall(require("src.colosseum.render.Ps35Draw").draw, e.sys, project, e.groups,
                        function(file) return ui:image(file) end, {})
      self.psDrawn = (self.psDrawn or 0) + (okD and #e.sys.particles or 0)
    end
  end
  g.setCanvas()
  g.pop()
  self.drawMs = (love.timer.getTime() - t0) * 1000
  g.push("all")
  g.origin()
  g.setColor(1, 1, 1, 1)
  g.draw(self.canvas, v.x, v.y)
  -- the two POKeMON (RECONSTRUCTED placement): mine sinks away, theirs rises
  local half = self.frames / 2
  local k = frame < half and frame / half or (frame - half) / half
  local who = frame < half and self.pics.gave or self.pics.got
  local ps = math.floor(math.min(cw, ch) * 0.42)
  self.holder = self.holder or {}
  local pic = picture(self.f, who, ps, ps, self.holder)
  if pic then
    local sc = frame < half and (1 - 0.85 * k) or (0.15 + 0.85 * k)
    local cy = frame < half and (v.y + ch * (0.42 + 0.30 * k)) or (v.y + ch * (0.72 - 0.30 * k))
    g.setColor(1, 1, 1, frame < half and (1 - k * 0.6) or (0.4 + 0.6 * k))
    g.draw(pic, v.x + cw / 2, cy, 0, sc, sc, ps / 2, ps / 2)
  end
  g.pop()
  -- the line: start / bye-bye / was traded
  local key = frame < half * 0.6 and "start" or (frame < self.frames and "bye" or "done")
  local text = self:line(key) or (key == "done" and ("%s came from %s!"):format(self.vars["3"], self.vars.M) or "Trading...")
  local x0, _, x1, y1 = U.space(ctx)
  local w = math.min(600, x1 - x0 - 24)
  local lines = {}
  for part in tostring(text):gmatch("[^\n]+") do for _, l in ipairs(U.wrap(ctx, part, w - 48)) do lines[#lines + 1] = l end end
  local lh = U.lineHeight(ctx) + 4
  local h = 26 + math.min(3, #lines) * lh
  local y = math.min(480, y1) - h - 14
  U.window(ctx, (640 - w) / 2, y, w, h, t)
  for i = 1, math.min(3, #lines) do U.text(ctx, lines[i], (640 - w) / 2 + 24, y + 12 + (i - 1) * lh, U.WHITE) end
  if self:finished() then U.text(ctx, "A", (640 + w) / 2 - 36, y + h - lh, U.DIM) end
end

return T
