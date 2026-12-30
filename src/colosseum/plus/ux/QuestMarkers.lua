-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ PLUS UX round 1: QUEST MARKERS (user request 2026-12-18).
--
-- A + person who has something for Wes in a SIDE QUEST shows a spiky "shout" speech bubble with a "!" over the head:
-- YELLOW from afar, GREEN while Wes stands in talking distance AND faces that person (the very test A uses: the field's
-- FieldEvents:facingNpc(), then the counter reach of assets/Counter - PlusField:pressA's order), back to yellow when not.
--
-- WHO (data-driven, from the quest files; no per-NPC lists):
--   a person is LINKED to quest q when its `talk` / `trainer` names q's namespace ("q.talk_x"), when it is q's giver
--   (q.speakers[q.giver].npc), or when the entity says `quest = "q"`. A linked person gets a mark when q is a SIDE quest
--   (q.type == "side"), not done, and
--     * NOT STARTED: q's `offer` holds (or q has none) and the person is the giver - or, with no giver, a linked talker
--       within M.REACH of q's first step / q.where (same room);
--     * STARTED: the NEXT step(s) need them - an unticked step (its `flag` not set) placed within M.REACH of the person
--       (step.where, same room) or naming them (step.npc = "id"); the LAST step (the hand-in) counts only once every
--       earlier step is ticked. Steps somewhere else (items, triggers, places) mark nobody.
--   Opt-outs: q.marker = false, step.marker = false, an entity's marker = false. step.npc names a person explicitly.
-- MAIN quests (decision, documented in COLOSSEUM_PLUS.md 16.x by the coordinator): proposed as a different shape and
-- colour - an AMBER DIAMOND with a "!" (M.SHOW_MAIN, default true: the user turned main-quest markers on, 2026-12-18).
--
-- WHEN: hidden in scenes / message boxes / menus / battles / fades / the room editor (PlusField:idle and friends), and when
-- OPTIONS > TEXT & GAMEPLAY > QUEST MARKERS is OFF (ColoOptionsSettings `questMarkers`, default ON).
--
-- DRAWN in the field's 3D pass (one "-- plusux1" line each in Field.draw3d, hm/HmGround.draw3d and road/RoadPatch's draw,
-- before the post chain): a camera-facing quad over the person's HEAD JOINT (the rig's highest joint, re-posed with the
-- person's clip and frame, so it follows walking and idling; the model's top as the fallback), pulled toward the camera so
-- the person's own model never covers it (walls between still do), with a floor on its screen size so it stays readable on
-- a phone far away. The bubble art is ORIGINAL, drawn at run time into two small canvases (no files).

local M = {}
M.ON = true
M.SHOW_MAIN = true       -- main-quest givers too (amber diamond) - coordinator 2026-12-18: the user turned them ON
M.REACH = 48             -- a step's spot within this of a person = that person's step (room units)
M.RECHECK = 0.25         -- the marked set is recomputed this often (s)
M.SIZE = 10.5            -- the bubble's width in room units near the camera
M.MIN_SCREEN = 0.05      -- its smallest height as a share of the view's height (far away / phones)
M.MAX_SCREEN = 0.09      -- and its largest (close up)
M.GAP = 1.0              -- over the head's top
M.PULL = 14              -- toward the camera (never inside the person's own model)
M.FAR = 2400             -- not drawn past this from the camera's target (roads cull people at ~2600)
M.FADE = 7               -- alpha per second
M.stats = { ticks = 0, marked = 0, green = 0, draws = 0, quads = 0, texErr = nil, shaderErr = nil, posed = 0, fallbackTop = 0 }
M.state = nil            -- { f, session, list = { [actor] = { kind, alpha, green, pop } }, visible, t }

-- ---- the rules (pure: tests) ------------------------------------------------------------------------------------------
local function nsOf(e) return (type(e.talk) == "string" and e.talk or type(e.trainer) == "string" and e.trainer or ""):match("^([^%.]+)%.") end
M.nsOf = nsOf

local function giverNpc(q)
  local sp = q.giver and type(q.speakers) == "table" and q.speakers[q.giver]
  return type(sp) == "table" and sp.npc or nil
end
M.giverNpc = giverNpc

-- the giver index per content table (weak: a reload builds a new one)
local index = setmetatable({}, { __mode = "k" })
local function giversOf(c)
  local ix = index[c]
  if ix then return ix end
  ix = {}
  for id, q in pairs(c.quests or {}) do
    local g = giverNpc(q)
    if g then ix[g] = ix[g] or {}; ix[g][#ix[g] + 1] = id end
  end
  for _, l in pairs(ix) do table.sort(l) end
  index[c] = ix
  return ix
end

-- the quest ids a person is linked to (sorted, unique)
function M.questsOf(c, e)
  local out, seen = {}, {}
  local function add(id) if id and not seen[id] and c.quests and c.quests[id] then seen[id] = true; out[#out + 1] = id end end
  add(nsOf(e))
  if type(e.quest) == "string" then add(e.quest) end
  for _, id in ipairs(giversOf(c)[e.id] or {}) do add(id) end
  table.sort(out)
  return out
end

local function near(w, e, room, reach)
  if type(w) ~= "table" or w.room ~= room or type(w.x) ~= "number" or type(w.z) ~= "number" then return false end
  local dx, dz = (e.x or 0) - w.x, (e.z or 0) - w.z
  return dx * dx + dz * dz <= reach * reach
end

local function kindOf(q)
  if q.type == "side" then return "side" end
  if q.type == "main" and M.SHOW_MAIN then return "main" end
  return nil
end

-- does quest q (id qid) need person e (in room `room`) now? store = PlusSave store; cond(c) -> bool (the offer)
function M.needs(q, qid, store, e, room, cond)
  if q.marker == false then return false end
  local steps = type(q.steps) == "table" and q.steps or {}
  local reach = tonumber(q.markerReach) or M.REACH
  local st = store:quest(qid)
  if st == "done" then return false end
  local linkedTalk = nsOf(e) == qid or e.quest == qid
  local g = giverNpc(q)
  if st == nil then
    if q.offer ~= nil and not (cond and cond(q.offer)) then return false end
    if g then return g == e.id end
    if not linkedTalk then return false end
    local w = (steps[1] and steps[1].where) or q.where
    if w == nil then return false end -- nowhere to place it (gym halls: their hands are trainers, not quest people)
    return near(w, e, room, reach)
  end
  -- started: the next unticked step(s)
  local n = #steps
  local allBefore = true
  for i, s in ipairs(steps) do
    local done = s.flag and store:flag(qid .. "." .. s.flag) or false
    if not done and s.flag and s.marker ~= false and (i < n or allBefore) then
      if s.npc ~= nil then
        if s.npc == e.id then return true end
      elseif (linkedTalk or g == e.id) and near(s.where, e, room, reach) then return true end
    end
    if not done then allBefore = false end
  end
  return false
end

-- the mark for entity e: "side" | "main" | nil
function M.markFor(c, store, e, room, cond)
  if type(e) ~= "table" or e.marker == false or not (e.talk or e.trainer) then return nil end
  local best
  for _, qid in ipairs(M.questsOf(c, e)) do
    local q = c.quests[qid]
    local k = kindOf(q)
    if k and M.needs(q, qid, store, e, room, cond) then
      if k == "side" then return "side" end
      best = best or k
    end
  end
  return best
end

-- the option (OPTIONS > TEXT & GAMEPLAY > QUEST MARKERS)
function M.enabled()
  if not M.ON then return false end
  local ok, v = pcall(function()
    local S = require("src.colosseum.ColoOptionsSettings")
    return S.get(S.load(), "questMarkers")
  end)
  if ok and v == false then return false end
  return true
end

-- the person Wes would talk to with A now (PlusField:pressA's order)
function M.talkTarget(f)
  local ev = f and f.events
  if not (ev and ev.facingNpc) then return nil end
  local ok, n = pcall(ev.facingNpc, ev)
  n = ok and n or nil
  if not (n and n.plus and n.plusKind == "npcs" and (n.plus.talk or n.plus.trainer)) then
    local okC, cn = pcall(function() return require("src.colosseum.plus.assets.Counter").facing(f) end)
    if okC and cn then n = cn end
  end
  if not (n and n.plus and n.plusKind == "npcs" and (n.plus.talk or n.plus.trainer)) then return nil end
  return n
end

-- may marks show now? (scenes, boxes, menus, battle, fades, the editor)
function M.quiet(session, f)
  if not (session and f and f.player) then return true end
  local pf = session.field
  if f.battle or f.playerHidden then return true end
  if pf and pf.fade then return true end
  if pf and pf.editing then return true end
  if session.editor and session.editor.active then return true end
  if pf and pf.idle and not pf:idle(f) then return true end
  local cut = f.scripts and f.scripts.cut
  if cut and cut.active then return true end
  return false
end

-- ---- per frame ---------------------------------------------------------------------------------------------------------
function M.tick(session, f, dt)
  M.stats.ticks = M.stats.ticks + 1
  do local okO, OP = pcall(require, "src.colosseum.plus.ux.ObjectPrompts"); if okO then local okT, eT = pcall(OP.tick, session, f, dt); if not okT then OP.lastError = tostring(eT) end end end -- plusux2: object prompts + distance icons (plus/ux/ObjectPrompts)
  dt = dt or 0
  local st = M.state
  if not f or not session then if st then st.visible = false end return end
  if not st or st.f ~= f or st.session ~= session then st = { f = f, session = session, list = {}, t = M.RECHECK, clock = 0 }; M.state = st end
  st.clock = st.clock + dt
  local pf = session.field
  local c = session.watcher and session.watcher.content
  local on = M.enabled() and c ~= nil
  st.visible = on and not M.quiet(session, f)
  st.t = st.t + dt
  if on and st.t >= M.RECHECK then
    st.t = 0
    local room = f.rec and f.rec.name
    local cond = function(cnd) return pf:cond(cnd, f) end
    local keep = {}
    local n = 0
    for _, a in ipairs(f.npcs or {}) do
      if a.plus and a.plusKind == "npcs" and not a.isGhost and not a.online then -- cpwreck2: never an online player's ghost (ColoPresence a.isGhost / src/online world ghosts)
        local okK, k = pcall(M.markFor, c, session.store, a.plus, room, cond)
        if okK and k then
          local old = st.list[a]
          keep[a] = old or { alpha = 0, green = false, pop = 0 }
          keep[a].kind = k
          keep[a].gone = nil
          n = n + 1
        end
      end
    end
    -- ones that lost their mark fade out first
    for a, m in pairs(st.list) do if not keep[a] and m.alpha > 0.01 then m.gone = true; keep[a] = m end end
    st.list = keep
    M.stats.marked = n
  elseif not on then st.list = {} end
  local target = st.visible and M.talkTarget(f) or nil
  local greens = 0
  for a, m in pairs(st.list) do
    local want = (st.visible and not m.gone and not a.hidden) and 1 or 0
    if m.alpha < want then m.alpha = math.min(want, m.alpha + M.FADE * dt) else m.alpha = math.max(want, m.alpha - M.FADE * dt) end
    local g = (a == target) and not m.gone
    if g ~= m.green then m.green = g; m.pop = 1 end
    m.pop = math.max(0, m.pop - dt * 4)
    if g then greens = greens + 1 end
    if m.gone and m.alpha <= 0.01 then st.list[a] = nil end
  end
  M.stats.green = greens
  M.ensureArt()
end

-- ---- the art (original; two canvases made once, outside the draw) -------------------------------------------------------
M.ART_W, M.ART_H = 256, 320
M.COLOURS = {
  side = { fill = { 1.00, 0.83, 0.10 }, light = { 1.00, 0.95, 0.58 }, edge = { 0.24, 0.13, 0.00 }, mark = { 0.18, 0.09, 0.00 } },
  green = { fill = { 0.30, 0.87, 0.34 }, light = { 0.76, 1.00, 0.70 }, edge = { 0.03, 0.22, 0.06 }, mark = { 0.02, 0.17, 0.04 } },
  main = { fill = { 1.00, 0.55, 0.12 }, light = { 1.00, 0.82, 0.55 }, edge = { 0.28, 0.08, 0.00 }, mark = { 0.22, 0.05, 0.00 } },
}
M.art = {}

-- the spiky bubble outline: n spikes around (cx, cy), radii r1 (tips) / r2 (valleys), squashed by sy; a tail down
function M.spikes(cx, cy, r1, r2, n, sy, tail)
  local pts = {}
  for i = 0, n * 2 - 1 do
    local a = -math.pi / 2 + i * math.pi / n
    local r = (i % 2 == 0) and r1 or r2
    pts[#pts + 1] = { cx + math.cos(a) * r, cy + math.sin(a) * r * sy }
  end
  if tail then
    -- the bottom valley nearest straight down becomes the tail's root: insert a long spike pointing down-left
    local best, bi = nil, nil
    for i, p in ipairs(pts) do local d = math.abs(p[1] - (cx - r2 * 0.25)) + (p[2] < cy and 1e9 or 0); if not best or d < best then best, bi = d, i end end
    table.insert(pts, bi + 1, { tail[1], tail[2] })
  end
  return pts
end

local function fan(g, cx, cy, pts)
  for i = 1, #pts do
    local a, b = pts[i], pts[i % #pts + 1]
    g.polygon("fill", cx, cy, a[1], a[2], b[1], b[2])
  end
end

local function drawArt(kind)
  local g = love.graphics
  local W, H = M.ART_W, M.ART_H
  local okC, cv = pcall(g.newCanvas, W, H, { mipmaps = "auto" })
  if not okC then okC, cv = pcall(g.newCanvas, W, H) end
  if not okC then M.stats.texErr = tostring(cv); return nil end
  local col = M.COLOURS[kind]
  g.push("all")
  g.setCanvas(cv)
  g.clear(0, 0, 0, 0)
  g.origin()
  g.setShader()
  g.setBlendMode("alpha")
  local cx, cy = W / 2, 132
  if kind == "main" then
    -- the main-quest proposal: a diamond tag
    local function dia(r, c) g.setColor(c[1], c[2], c[3], 1); g.polygon("fill", cx, cy - r * 1.15, cx + r, cy, cx, cy + r * 1.15, cx - r, cy) end
    dia(112, col.edge); dia(98, col.fill); dia(70, col.light); dia(62, col.fill)
  else
    local tail = { cx - 40, H - 14 }
    local outer = M.spikes(cx, cy, 124, 96, 13, 0.92, { tail[1], tail[2] })
    local mid = M.spikes(cx, cy, 108, 84, 13, 0.92, { tail[1] + 7, tail[2] - 22 })
    local inner = M.spikes(cx, cy, 82, 70, 13, 0.92, nil)
    g.setColor(col.edge[1], col.edge[2], col.edge[3], 1); fan(g, cx, cy, outer)
    g.setColor(col.fill[1], col.fill[2], col.fill[3], 1); fan(g, cx, cy, mid)
    g.setColor(col.light[1], col.light[2], col.light[3], 1); fan(g, cx, cy, inner)
    g.setColor(col.fill[1], col.fill[2], col.fill[3], 1); g.ellipse("fill", cx, cy + 4, 70, 62)
  end
  -- the "!": a tapered bar and a dot, with a pale rim
  local mk = col.mark
  g.setColor(1, 1, 1, 0.55)
  g.polygon("fill", cx - 25, cy - 78, cx + 25, cy - 78, cx + 16, cy + 24, cx - 16, cy + 24)
  g.circle("fill", cx, cy - 76, 25)
  g.circle("fill", cx, cy + 52, 23)
  g.setColor(mk[1], mk[2], mk[3], 1)
  g.polygon("fill", cx - 21, cy - 74, cx + 21, cy - 74, cx + 13, cy + 20, cx - 13, cy + 20)
  g.circle("fill", cx, cy - 74, 21)
  g.circle("fill", cx, cy + 52, 19)
  g.setCanvas()
  g.pop()
  pcall(function() cv:setFilter("linear", "linear"); if cv.setMipmapFilter then cv:setMipmapFilter("linear") end end)
  return cv
end

function M.ensureArt()
  if not (love and love.graphics and love.graphics.newCanvas) then return false end
  if M.art.side and M.art.green and M.art.main then return true end
  if love.graphics.getCanvas and love.graphics.getCanvas() then return false end -- never inside another canvas pass
  for _, k in ipairs({ "side", "green", "main" }) do if not M.art[k] then M.art[k] = drawArt(k) end end
  return M.art.side ~= nil
end

-- ---- the 3D pass -------------------------------------------------------------------------------------------------------
local SH = [[
#ifdef VERTEX
uniform mat4 viewProj; // and2: vertex-only uniforms inside VERTEX (GLES link)
uniform float flipY;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    vec4 p = viewProj * vec4(vertex_position.xyz, 1.0);
    p.y *= flipY;
    return p;
}
#endif
#ifdef PIXEL
vec4 effect(vec4 color, Image tex, vec2 uv, vec2 sc)
{
    vec4 c = Texel(tex, uv) * color;
    if (c.a < 0.02) discard;
    return c;
}
#endif
]]
local shader
local function getShader()
  if shader == nil then
    local ok, sh = pcall(love.graphics.newShader, SH)
    shader = ok and sh or false
    if not ok then M.stats.shaderErr = tostring(sh) end
  end
  return shader or nil
end
local quad
local function getQuad()
  if not quad then
    quad = love.graphics.newMesh({ { "VertexPosition", "float", 3 }, { "VertexTexCoord", "float", 2 } },
      { { 0, 0, 0, 0, 0 }, { 1, 0, 0, 1, 0 }, { 1, 1, 0, 1, 1 }, { 0, 1, 0, 0, 1 } }, "fan", "dynamic")
  end
  return quad
end

-- the rig's head: its highest joint at rest; the model's top over it
local heads = setmetatable({}, { __mode = "k" })
local function headInfo(a)
  local m = a.m
  if not m then return nil end
  local h = heads[m]
  if h ~= nil then return h or nil end
  local rec = m.rec or {}
  local top = rec.bmax and rec.bmax[2] or a.height or 17
  local sk = m.mesh and m.mesh.skin and m.mesh.skin.skeleton
  h = { top = top }
  if sk and sk.restWorld then
    local best, by
    for j, w in pairs(sk.restWorld) do if type(w) == "table" and w[8] and (not by or w[8] > by) then best, by = j, w[8] end end
    if best and by and by > top * 0.4 and by <= top * 1.05 then h.joint, h.restY, h.over = best, by, math.max(0, top - by) end
  end
  heads[m] = h
  return h
end

-- the head's top over the feet (model units), following the current clip / frame
function M.headTop(a)
  local h = headInfo(a)
  if not h then return a.height or 17 end
  if h.joint and a.clip and a.m.mesh and a.m.mesh.setPose and a.m.mesh.skin and a.m.mesh.skin.skeleton then -- kyogre2: a mesh posed without a skin (it errored inside draw3d's push: the DIVE crash)
    local sk = a.m.mesh.skin.skeleton
    local ok = pcall(a.m.mesh.setPose, a.m.mesh, a.clip, a.frame or 0)
    local w = ok and sk.world and sk.world[h.joint]
    if w and w[8] and w[8] > h.restY * 0.5 and w[8] < h.restY * 1.6 then M.stats.posed = M.stats.posed + 1; return w[8] + h.over end
  end
  M.stats.fallbackTop = M.stats.fallbackTop + 1
  return h.top
end

function M.draw3d(f, vp, view)
  do local OP = package.loaded["src.colosseum.plus.ux.ObjectPrompts"]; if OP then local okD, eD = pcall(OP.draw3d, f, vp, view); if not okD then OP.lastError = tostring(eD) end end end -- plusux2: object icons + the prompt over Wes
  local st = M.state
  if not (st and st.f == f and next(st.list)) then return end
  local B = package.loaded["src.colosseum.plus.PlusBoot"]
  if not (B and B.active == st.session) then return end
  if st.session.editor and st.session.editor.active then return end
  local sh = getShader()
  if not sh or not M.art.side then return end
  local g = love.graphics
  -- the camera: right / up / back rows of the view matrix, its position
  local rx, ry, rz = view[1], view[2], view[3]
  local ux, uy, uz = view[5], view[6], view[7]
  local ex = -(view[1] * view[4] + view[5] * view[8] + view[9] * view[12])
  local ey = -(view[2] * view[4] + view[6] * view[8] + view[10] * view[12])
  local ez = -(view[3] * view[4] + view[7] * view[8] + view[11] * view[12])
  local tanHalf = math.tan(math.rad(22.5))
  local ct = f.camTarget
  g.push("all")
  g.setShader(sh)
  sh:send("viewProj", "row", { { vp[1], vp[2], vp[3], vp[4] }, { vp[5], vp[6], vp[7], vp[8] }, { vp[9], vp[10], vp[11], vp[12] }, { vp[13], vp[14], vp[15], vp[16] } })
  sh:send("flipY", -1)
  g.setMeshCullMode("none")
  g.setBlendMode("alpha")
  g.setDepthMode("lequal", true) -- writes depth: the effects drawn after (particles in the post chain) stay behind it
  local mesh = getQuad()
  local drawn = 0
  for a, m in pairs(st.list) do
    local far = ct and ((a.x - ct[1]) ^ 2 + (a.z - ct[3]) ^ 2 > M.FAR * M.FAR)
    if m.alpha > 0.01 and not a.hidden and not far then
      local top = a.y + M.headTop(a) + M.GAP
      local d = math.sqrt((a.x - ex) ^ 2 + (top - ey) ^ 2 + (a.z - ez) ^ 2)
      local hgt = M.SIZE * 1.25
      local minH, maxH = M.MIN_SCREEN * 2 * d * tanHalf, M.MAX_SCREEN * 2 * d * tanHalf
      if hgt < minH then hgt = minH elseif hgt > maxH then hgt = maxH end
      local s = 1 + 0.22 * math.sin(math.min(1, m.pop) * math.pi) -- the pop when it changes colour
      hgt = hgt * s
      local bob = math.sin((st.clock or 0) * 3.2 + (a.x or 0) * 0.05) * hgt * 0.035
      -- the bubble's bottom (its tail) sits on the head; pulled toward the camera along the line to the eye (the same
      -- place on screen, in front of the person's own model)
      local lift = hgt * 0.5 + bob -- along the camera's up: the quad's bottom edge sits on the head point on screen
      local px, py, pz = a.x + ux * lift, top + uy * lift, a.z + uz * lift
      local tx, ty, tz = ex - px, ey - py, ez - pz
      local tl = math.sqrt(tx * tx + ty * ty + tz * tz)
      local pull = math.min(M.PULL, tl * 0.5)
      if tl < 1e-3 then tl = 1 end
      local cx, cy, cz = px + tx / tl * pull, py + ty / tl * pull, pz + tz / tl * pull
      local k = (tl - pull) / tl -- keep its size on screen after the pull
      hgt = hgt * k
      local wdt = hgt * (M.ART_W / M.ART_H)
      local hw, hh = wdt / 2, hgt / 2
      mesh:setVertex(1, cx - rx * hw + ux * hh, cy - ry * hw + uy * hh, cz - rz * hw + uz * hh, 0, 0)
      mesh:setVertex(2, cx + rx * hw + ux * hh, cy + ry * hw + uy * hh, cz + rz * hw + uz * hh, 1, 0)
      mesh:setVertex(3, cx + rx * hw - ux * hh, cy + ry * hw - uy * hh, cz + rz * hw - uz * hh, 1, 1)
      mesh:setVertex(4, cx - rx * hw - ux * hh, cy - ry * hw - uy * hh, cz - rz * hw - uz * hh, 0, 1)
      local tex = (m.green and M.art.green) or (m.kind == "main" and M.art.main) or M.art.side
      mesh:setTexture(tex)
      g.setColor(1, 1, 1, m.alpha)
      g.draw(mesh)
      drawn = drawn + 1
    end
  end
  g.pop()
  M.stats.draws = M.stats.draws + 1
  M.stats.quads = drawn
end

-- a line for logs / harnesses
function M.describe()
  local st = M.state
  local out = {}
  for a, m in pairs(st and st.list or {}) do
    out[#out + 1] = ("%s:%s%s a%.2f"):format(tostring(a.plusId), m.kind or "?", m.green and "/GREEN" or "", m.alpha)
  end
  table.sort(out)
  return ("visible %s marks [%s]"):format(tostring(st and st.visible), table.concat(out, " "))
end

return M
