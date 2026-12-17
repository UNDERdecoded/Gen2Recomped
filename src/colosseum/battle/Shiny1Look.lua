-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- A SHINY POKeMON'S 3D MODEL AND SPARKLE (shiny round 1), from the game's code (Shiny1Import has the
-- addresses): the model maker 0x801DE190 takes the shiny form's OWN model when the species has a
-- row in its shiny table (pkx_rare_*), else it recolours the ordinary one with the .pkx's block
-- (0x801DCE0C: channel sources + colour on every material); the send-out (0x80208C18) plays kind-4
-- sequence 0x67 after OUT for a shiny POKeMON (FORMATS: the sequence table).
--
-- The port:
--   * BattleApp.monActor wrapped: a shiny POKeMON's actor is made from the shiny model when the
--     cache lists one (FieldSummary17.archiveFor answered with it for that one call), else the
--     actor carries the recolour (a.shiny1);
--   * FieldActor.draw wrapped: an actor with a.shiny1 is drawn with each part's texture swapped for
--     a recoloured copy (made once per texture on the GPU: a canvas the texture's size, drawn through
--     the swap shader) and its diffuse colour recoloured the same way; the parts are put back after
--     the draw (the model is shared by every actor of the species);
--   * the summary's picture (FieldSummary17.view / render) the same;
--   * the sparkle: BattleApp.eventDone wrapped over fx/SnagFx1's - the send-out
--     stages fx/SnagFx1 builds (THROW, OPEN, OUT) get one more for a shiny POKeMON: the sparkle's
--     sequence (Shiny1Import's id; the disc's "wzx_rarepoke" by name on an older cache).
-- RECONSTRUCTED: the TEV arithmetic - out.rgba = (in[src.r], in[src.g], in[src.b], in[src.a]) x
-- colour byte / 0x7F (0x7F = unchanged, as the game's neutral test), once per pixel: the factor on
-- the texture (on the material colour for an untextured part), the channel sources on both (a swap
-- commutes with the TEV's texture x colour product).
-- Older caches (no colosseum_shiny1.lua): faces / icons / sparkle by name show, the model does not
-- change colour.

local M = {}
M.OFF = false
M.stats = { recoloured = 0, rare = 0, draws = 0, sparkles = 0, summary = 0 }

local okBit, bit = pcall(require, "bit")

function M.data(f)
  if not (f and f.cache) then return nil end
  if f._shiny1Doc ~= nil then return f._shiny1Doc or nil end
  local d = require("src.colosseum.Shiny1Import").load(f.cache)
  f._shiny1Doc = d or false
  return d
end

-- the recolour of an archive (nil = none); the shiny model archive of a species (nil = none)
function M.recolour(f, archive)
  local d = M.data(f)
  return d and d.models and archive and d.models[archive] or nil
end
function M.rareFor(f, species)
  local d = M.data(f)
  local a = d and d.rare and d.rare[species]
  if not a then return nil end
  local S17 = require("src.colosseum.field.FieldSummary17")
  return S17.record(f, a) and a or nil
end
function M.sparkleId(self)
  local d = M.data(self and self.f)
  if d and d.sparkle then return d.sparkle end
  local ok, SP = pcall(require, "src.colosseum.battle.fx.SeqPlayer1")
  local D = ok and SP.data(self.f)
  return D and D.names and D.names["wzx_rarepoke"] or nil
end

-- pure: the colour a recolour gives c = { r, g, b, a } (0..1)
function M.apply(rc, c)
  local s = rc.s or { 0, 1, 2, 3 }
  local k = rc.c or { 0x7F, 0x7F, 0x7F, 0x7F }
  local out = {}
  for i = 1, 4 do
    local v = (c[(s[i] or (i - 1)) + 1] or 1) * (k[i] or 0x7F) / 0x7F
    out[i] = math.max(0, math.min(1, v))
  end
  return out
end

-- ---- the GPU recolour of a texture ----------------------------------------------------------------
local SHADER = [[
uniform mat4 swz;
uniform vec4 mul;
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 screen)
{
    vec4 t = Texel(tex, uv);
    return clamp((swz * t) * mul, 0.0, 1.0);
}
]]
local shader
local function swapMatrix(s)
  -- row i picks channel s[i] (sent with the "row" layout)
  local rows = { { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 } }
  for i = 1, 4 do rows[i][(s[i] or (i - 1)) + 1] = 1 end
  return rows
end
M.swapMatrix = swapMatrix

local cache = setmetatable({}, { __mode = "k" }) -- image -> { [key] = canvas }
local function keyOf(rc)
  local s, c = rc.s or { 0, 1, 2, 3 }, rc.c or { 127, 127, 127, 127 }
  return table.concat(s, ",") .. "|" .. table.concat(c, ",")
end

function M.texture(img, rc)
  if not (img and rc and love and love.graphics) then return img end
  local per = cache[img]
  if not per then per = {}; cache[img] = per end
  local key = rc._key or keyOf(rc)
  rc._key = key
  local c = per[key]
  if c ~= nil then return c or img end
  local g = love.graphics
  if shader == nil then
    local ok, sh = pcall(g.newShader, SHADER)
    shader = ok and sh or false
    if not ok then M.lastError = tostring(sh) end
  end
  if not shader then per[key] = false; return img end
  local ok, made = pcall(function()
    local w, h = img:getDimensions()
    local cv = g.newCanvas(w, h, { dpiscale = 1 })
    g.push("all")
    g.setCanvas(cv)
    g.origin()
    g.setScissor()
    g.clear(0, 0, 0, 0)
    g.setShader(shader)
    shader:send("swz", "row", swapMatrix(rc.s or { 0, 1, 2, 3 }))
    local k = rc.c or { 127, 127, 127, 127 }
    shader:send("mul", { k[1] / 0x7F, k[2] / 0x7F, k[3] / 0x7F, k[4] / 0x7F })
    g.setBlendMode("replace", "premultiplied")
    g.setColor(1, 1, 1, 1)
    g.draw(img, 0, 0)
    g.pop()
    local mn, mg = img:getFilter()
    cv:setFilter(mn, mg)
    return cv
  end)
  per[key] = ok and made or false
  if ok then M.stats.recoloured = M.stats.recoloured + 1 else M.lastError = tostring(made) end
  return ok and made or img
end

-- run fn with cm's parts recoloured (put back afterwards, also on an error)
function M.with(cm, rc, fn, ...)
  if M.OFF or not (cm and cm.parts and rc) then return fn(...) end
  local saved = {}
  for i, p in ipairs(cm.parts) do
    saved[i] = { p.image, p.diffuse }
    if p.image then p.image = M.texture(p.image, rc) end
    if p.diffuse then
      -- the colour factor once: on the texture of a textured part, else on its material colour (the
      -- channel sources on both: a swap commutes with the TEV's texture x colour product)
      local textured = saved[i][1] ~= nil
      p._shiny1D = p._shiny1D or {}
      local key = (rc._key or keyOf(rc)) .. (textured and "|t" or "")
      rc._key = rc._key or keyOf(rc)
      local d = p._shiny1D[key]
      if not d or p._shiny1From ~= saved[i][2] then
        d = M.apply(textured and { s = rc.s } or rc, p.diffuse)
        p._shiny1D[key] = d
        p._shiny1From = saved[i][2]
      end
      p.diffuse = d
    end
  end
  local r = { pcall(fn, ...) }
  for i, p in ipairs(cm.parts) do
    if saved[i] then p.image, p.diffuse = saved[i][1], saved[i][2] end
  end
  M.stats.draws = M.stats.draws + 1
  if not r[1] then error(r[2], 0) end
  return unpack(r, 2)
end

-- ---- install --------------------------------------------------------------------------------------
local done = setmetatable({}, { __mode = "k" })
local function wrap(tbl, key, make)
  if type(tbl) ~= "table" then return end
  local cur = tbl[key]
  if type(cur) ~= "function" then return end
  done[tbl] = done[tbl] or {}
  if done[tbl][key] then return end
  done[tbl][key] = true
  tbl[key] = make(cur)
end

-- the sparkle: one more send-out stage for a shiny POKeMON
local function addSparkle(self, e)
  if e.shiny1 or not e.fxSendOut then return end
  e.shiny1 = true
  local id
  for _, so in ipairs(e.fxSendOut) do
    local last = so.stages and so.stages[#so.stages]
    local a = last and last.a
    if a and a.mon and a.mon.shiny then
      id = id or M.sparkleId(self)
      if id then
        so.stages[#so.stages + 1] = { id = id, a = a, shiny1 = true }
        M.stats.sparkles = M.stats.sparkles + 1
      end
    end
  end
end

-- once, over fx/SnagFx1's (it builds e.fxSendOut and plays its stages; installed here first when it
-- was not yet - its own guard keeps it single)
function M.wrapEventDone(BA)
  pcall(function() require("src.colosseum.battle.fx.SnagFx1").install(BA) end)
  wrap(BA, "eventDone", function(cur) return function(self, e, dt)
    if not M.OFF and e and e.fxSendOut and not e.shiny1 then pcall(addSparkle, self, e) end
    return cur(self, e, dt)
  end end)
end

-- the actors BattleApp.new already made (loadScene runs inside new, before the roll): dressed now
function M.dress(app)
  if M.OFF or not (app and app.actors) then return 0 end
  local n = 0
  for m, a in pairs(app.actors) do
    if type(m) == "table" and m.shiny and a and not a.shiny1 and not a.shiny1Rare then
      local rare = M.rareFor(app.f, m.species)
      if rare and app.monActor then
        local hidden = a.hidden
        app.actors[m] = nil
        local ok, na = pcall(app.monActor, app, m, m.side or 2, m.slot or 1)
        if ok and na then na.hidden = hidden; n = n + 1 else app.actors[m] = a end
      else
        a.shiny1 = M.recolour(app.f, a.archive)
        if a.shiny1 then n = n + 1 end
      end
    end
  end
  return n
end

-- THE SHINY FACE: the face table's shiny rows (Battle19Import: species row +0x116) name the SAME
-- poke_face texture as the normal ones; their first byte differs (0x40 normal, 0xC0 shiny) and the
-- textures are 42 x 84 - the normal face on top, the shiny one under it (checked on the cache's
-- pictures). The HP box / party code draws the top 42 x 42 of the image it gets, so a shiny POKeMON
-- gets the lower half as its own picture. RECONSTRUCTED: bit 0x80 = the lower frame (the face
-- drawing code was not followed).
local halves = setmetatable({}, { __mode = "k" })
function M.lowerFace(img)
  if not (img and love and love.graphics and img.getDimensions) then return img end
  local w, h = img:getDimensions()
  if h < 84 or w < 42 then return img end
  local c = halves[img]
  if c ~= nil then return c or img end
  local ok, cv = pcall(function()
    local g = love.graphics
    local x = g.newCanvas(42, 42, { dpiscale = 1 })
    g.push("all")
    g.setCanvas(x); g.origin(); g.setScissor(); g.clear(0, 0, 0, 0)
    g.setShader(); g.setBlendMode("replace", "premultiplied"); g.setColor(1, 1, 1, 1)
    g.draw(img, g.newQuad(0, 42, 42, 42, w, h), 0, 0)
    g.pop()
    x:setFilter(img:getFilter())
    return x
  end)
  halves[img] = ok and cv or false
  return ok and cv or img
end

function M.install()
  local okB19, B19 = pcall(require, "src.colosseum.battle.Battle19")
  if okB19 then
    wrap(B19, "faceImage", function(o) return function(self, m, ...)
      if not (m and m.shiny) or M.OFF then return o(self, m, ...) end
      if m.faceImg and m._shiny1Face then return m.faceImg end
      m.faceImg = nil
      local img = o(self, m, ...)
      if img then img = M.lowerFace(img); m.faceImg = img; m._shiny1Face = true end
      return img
    end end)
  end
  local okA, BA = pcall(require, "src.colosseum.battle.BattleApp")
  local okS, S17 = pcall(require, "src.colosseum.field.FieldSummary17")
  local okF, FA = pcall(require, "src.colosseum.field.FieldActor")
  if okA then
    M.wrapEventDone(BA)
    wrap(BA, "monActor", function(o) return function(self, m, k, i, ...)
      if not (m and m.shiny and okS) or M.OFF then return o(self, m, k, i, ...) end
      local rare = M.rareFor(self.f, m.species)
      local a
      if rare then
        local oa = S17.archiveFor
        S17.archiveFor = function() return rare end
        local ok, r = pcall(o, self, m, k, i, ...)
        S17.archiveFor = oa
        if ok and r then a = r; a.shiny1Rare = rare; M.stats.rare = M.stats.rare + 1 end
      end
      if not a then
        a = o(self, m, k, i, ...)
        if a then a.shiny1 = M.recolour(self.f, a.archive) end
      end
      return a
    end end)
  end
  if okF then
    -- FieldActor's class table: A.draw (the module returns A)
    local A = FA
    wrap(A, "draw", function(o) return function(self, vp, view, opts, ...)
      local rc = self.shiny1
      if rc and not M.OFF and self.m and self.m.mesh then return M.with(self.m.mesh, rc, o, self, vp, view, opts, ...) end
      return o(self, vp, view, opts, ...)
    end end)
  end
  if okS then
    wrap(S17, "view", function(o) return function(bag, m, ...)
      if not (m and m.shiny) or M.OFF then return o(bag, m, ...) end
      local f = bag and bag.f
      local rare = M.rareFor(f, m.species)
      local st
      if rare then
        local oa = S17.archiveFor
        S17.archiveFor = function() return rare end
        local ok, r = pcall(o, bag, m, ...)
        S17.archiveFor = oa
        if ok then st = r end
      else
        st = o(bag, m, ...)
        if st and st.archive then st.shiny1 = M.recolour(f, st.archive) end
      end
      return st
    end end)
    wrap(S17, "render", function(o) return function(st, w, h, ...)
      if st and st.shiny1 and st.model and st.model.mesh and not M.OFF then
        M.stats.summary = M.stats.summary + 1
        return M.with(st.model.mesh, st.shiny1, o, st, w, h, ...)
      end
      return o(st, w, h, ...)
    end end)
  end
end

return M
