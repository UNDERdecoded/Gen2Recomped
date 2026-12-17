-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ SPEAKERS (foundation round 2): a name plate and a portrait on
-- the game's own message box for + dialogue.
--
-- The box itself is the field's (FieldEvents / FieldSkin: the disc's window
-- 0x40 art, its font, its NEXT arrow); a + line is an ordinary page there. A
-- page that carries a speaker (PlusScript: p.speaker, or the NPC that was
-- talked to) gets, above the box's left edge and in the same window art:
--   * a NAME PLATE: the speaker's name (original + text) in the game's menu font;
--   * a PORTRAIT: the speaker's own field model drawn live into a small
--     canvas, framed on the head (the model is the disc's, by reference, the
--     one the field already loaded for the NPC; posed with its idle clip); or,
--     for a POKeMON speaker (face = { species }), the same 3D framing of the
--     species' battle model. No picture is stored or shipped.
-- Without the game's window art (an old cache) a plain plate is drawn.

local M = {}
M.PORTRAIT = 84      -- the portrait box (640 x 480 units)
M.PLATE_H = 30
M.HEAD = 0.22        -- the top part of the model the portrait frames
M.stats = { plates = 0, portraits = 0, misses = 0, renderMs = 0 }

local function MM() return require("src.colosseum.render.ModelMesh") end

-- the camera for a head shot of a model record (pure: tests)
function M.headCam(rec, head)
  if not (rec and rec.bmin and rec.bmax) then return nil end
  local mn, mx = rec.bmin, rec.bmax
  local h = mx[2] - mn[2]
  if h <= 0 then return nil end
  local part = h * (head or M.HEAD)
  local cy = mx[2] - part * 0.55
  local cz = (mn[3] + mx[3]) / 2
  local dist = part * 2.6 + 2
  return { eye = { 0, cy + part * 0.05, mx[3] + dist }, target = { 0, cy, cz }, dist = dist, fovy = math.rad(30) }
end

local cache = setmetatable({}, { __mode = "k" })

-- render model m (FieldActor model) into a w x h canvas; clip / frame from the actor
function M.render(m, clip, frame, w, h, head)
  local st = cache[m]
  local g = love.graphics
  if not st then st = {}; cache[m] = st end
  if not st.canvas or st.canvas:getWidth() ~= w or st.canvas:getHeight() ~= h then
    if st.canvas then st.canvas:release() end
    st.canvas = g.newCanvas(w, h, { dpiscale = 1, msaa = 0 })
    st.canvas:setFilter("linear", "linear")
  end
  local c = M.headCam(m.rec, head)
  if not c then return nil end
  local t0 = love.timer.getTime()
  local mesh = m.mesh
  if mesh.skin then mesh:setPose(clip, frame or 0) end
  local view = MM().lookAt(c.eye[1], c.eye[2], c.eye[3], c.target[1], c.target[2], c.target[3])
  local proj = MM().perspective(c.fovy, w / h, math.max(0.05, c.dist * 0.05), c.dist * 20 + 100)
  local lights = { amb = { 0.45, 0.45, 0.45 }, inf = { { 0.3, 0.5, 0.8, 0.85, 0.85, 0.85 } } }
  g.push("all")
  g.origin()
  g.setScissor()
  g.setCanvas({ st.canvas, depth = true })
  g.clear(0, 0, 0, 0, true, 1)
  g.setColor(1, 1, 1, 1)
  mesh:draw(MM().mul4(proj, view), { flipY = -1, texMatrix = true, view = view, lights = lights })
  g.setCanvas()
  g.pop()
  M.stats.renderMs = (love.timer.getTime() - t0) * 1000
  return st.canvas
end

-- the model to show for a speaker: the NPC's actor, or a POKeMON's battle model
function M.modelFor(pf, f, sp)
  if sp.face and sp.face.species then
    local key = "sp" .. sp.face.species
    pf.faceModels = pf.faceModels or {}
    local got = pf.faceModels[key]
    if got == nil then
      got = false
      pcall(function()
        local S = require("src.colosseum.field.FieldSummary17")
        local rec = S.record(f, S.archiveFor(S.data(f), sp.face.species, 0))
        local mm = rec and require("src.colosseum.field.FieldActor").model(f, rec)
        if mm and mm.mesh then
          local A = require("src.colosseum.field.FieldActor")
          got = { m = mm, clip = A.clip(mm, A.roleClip(mm, nil, "idle")), head = 1 }
        end
      end)
      pf.faceModels[key] = got
    end
    if got then got.frame = ((got.frame or 0) + 1) % math.max(1, got.clip and got.clip.frames or 1) end
    return got or nil
  end
  local a = sp.npc and pf.npcIndex and pf.npcIndex[sp.npc]
  if a and a.m and a.m.mesh then return { m = a.m, clip = a.clip, frame = a.frame } end
  return nil
end

-- over the field's message box (called after the field has drawn)
function M.draw(pf, f, L)
  local ev = f and f.events
  local b = ev and ev.box
  local sp = b and b.plusSpeaker
  if not (sp and (sp.name or sp.npc or sp.face)) then return end
  local g = love.graphics
  local okU, GameUi = pcall(require, "src.colosseum.field.GameUi")
  local ui = okU and GameUi.get(f)
  local K = require("src.colosseum.field.FieldSkin")
  if not ui then
    if sp.name then
      local fnt = f:font(16 * L.u)
      g.setFont(fnt)
      local w = fnt:getWidth(sp.name) + 24 * L.u
      local x, y = L.view.x + 30 * L.u, L.view.y + L.view.h - 190 * L.u
      g.setColor(0.08, 0.1, 0.16, 0.92); g.rectangle("fill", x, y, w, fnt:getHeight() + 10 * L.u, 8, 8)
      g.setColor(1, 0.86, 0.35, 1); g.print(sp.name, x + 12 * L.u, y + 5 * L.u)
      g.setColor(1, 1, 1, 1)
    end
    return
  end
  ui:begin(L)
  local r = K.msgRect(ui, L)
  local nl = #(b.pages[b.page] or {})
  if nl > 3 then r = { x = r.x, y = r.y - (nl - 3) * 27, w = r.w, h = r.h } end
  local x = r.x + 8
  local P = M.PORTRAIT
  local mdl = M.modelFor(pf, f, sp)
  if mdl then
    local py = r.y - P - 4
    K.window(ui, x, py, P, P)
    local s = math.min(2, ui.s or 1)
    local w = math.max(32, math.floor((P - 12) * s + 0.5))
    local ok, cv = pcall(M.render, mdl.m, mdl.clip, mdl.frame, w, w, mdl.head)
    if ok and cv then
      g.setColor(1, 1, 1, 1)
      g.draw(cv, x + 6, py + 6, 0, (P - 12) / w, (P - 12) / w)
      M.stats.portraits = M.stats.portraits + 1
    else M.stats.misses = M.stats.misses + 1; M.lastError = not ok and tostring(cv) or nil end
    x = x + P + 6
  end
  if sp.name then
    local tw = ui:textWidth(K.F_MENU, sp.name)
    local pw = math.max(90, tw + 36)
    local py = r.y - M.PLATE_H - 4
    K.window(ui, x, py, pw, M.PLATE_H)
    ui:text(K.F_MENU, sp.name, x + 18, py + (M.PLATE_H - ui:lineHeight(K.F_MENU)) / 2 + 1,
      { color = { 1, 0.86, 0.35, 1 }, shadow = { 0, 0, 0, 0.6 } })
    M.stats.plates = M.stats.plates + 1
  end
  ui:finish()
end

return M
