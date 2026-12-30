-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE SCENE SHADER WITHOUT WHAT A PLAIN MODEL NEVER USES (GFX-ANDROID60-6, tag "-- droid606").
--
-- One shader draws everything: extra texture layers, colour stages, masks, reflections, water, debug views, spot lights ... A road's
-- land, grass, ribbon and rocks, a town's walls use none of that, yet every pixel of them carries it: the GPU keeps room for all of
-- it and runs fewer pixels at once (MEASURED, PC 1440p, a road's grass: 12.1 -> 8.1 ms with only the extra layers taken out).
-- A PLAIN variant is the same source with those switches written in as constants, each at the value that would be sent anyway, so the
-- driver's compiler takes the unused branches out. Same formulas, same numbers, same picture. "plain0" is for a frame without point and
-- spot lights, "plain" for one with them; "all0" / "all" are for the other standing models: only the settings are written in.
--   FIXED    a plain model's own switches (what makes a model plain: M.model)
--   SET      switches that only follow the settings: read off by letting Gfx's sendFrame talk to a note-taker (M.record). They are part
--            of the variant's key, so another setting is another variant
--   HELD     three switches CmdlMesh sends itself: noted as "already sent" for these shaders (GfxDroid60.uni), so it never sends them
-- Only next-gen's multi-target variants (Gfx.variant with a bucket named here). A variant that is not built yet, or does not build, is
-- not waited for: the full shader draws. M.ON = false = as before.

local M = { ON = true }
M.stats = { plain = 0, full = 0 }
M.BUCKETS = { "plain0", "all0", "plain", "all" }
M.IS = { plain0 = true, plain = true, all0 = true, all = true }
M.FIXED = {
  { "vec4", "gxlOp", "vec4(0.0, 0.0, 0.0, -1.0)", 4 }, { "vec4", "gxlSpec", "vec4(0.0, 0.0, 0.0, -1.0)" }, -- (gxlNoTexA stays: a town's walls have it on) (so does tevB: a town's coloured walls)
}
M.WATER = "ngKindIs%(2%.0%)" -- "is this water?": no (the switch ngWaterOn itself stays as set: with it off the shader guesses water from the alpha)
M.HELD = { { "float", "rgbMask", "0.0", key = "mask", v = 0 }, { "float", "envOp", "0.0", key = "envOp", v = 0 },
  { "float", "sphereBase", "0.0", key = "sph", v = 0 } }
M.NOLIGHT = { { "float", "ngLocCount", "0.0" }, { "float", "ngSpotIdx", "-1.0" } }
M.SET = { "ngOn", "ngLight", "ngBump", "ngSpec", "ngRefl", "ngRoomSpec", "ngCharShade", "ngSpecModel", "ngHiCap", "ngPomOn", "ngPomQuick", "ngPomSteps",
  "ngPomShSteps", "ngSurfNrmK", "ngSurfRel", "ngSurfCavK", "ngAoMode", "ngSurfTeAo", "ngSurfFix", "ngSurfDbg", "ngMatOn", "ngPbrOn", "ngWaterOn" }
local inSet = {}; for _, n in ipairs(M.SET) do inSet[n] = true end
M.shaders = setmetatable({}, { __mode = "k" }) -- the plain shaders (GfxDroid60.uni asks)

local function num(v) local s = ("%.9g"):format(v); if not s:find("[%.e]") then s = s .. ".0" end; return s end

-- pure: one uniform's declaration -> a constant; -> source, done?
function M.fix(src, ty, name, val, len)
  local k
  src, k = src:gsub("uniform%s+" .. ty .. "%s+" .. name .. (len and ("%[" .. len .. "%]") or "") .. "%s*;",
    function() return len and "" or ("const " .. ty .. " " .. name .. " = " .. val .. ";") end, 1)
  if k ~= 1 then return src, false end
  if len then src = src:gsub("([^%w_])" .. name .. "%[[^%]]*%]", function(a) return a .. val end) end -- (GLSL ES 1 has no constant arrays)
  return src, true
end

-- pure: the finished source for a bucket. set = { name = number } (M.record). -> source, how many switches were written in
function M.fold(src, bucket, set)
  local n = 0
  local function all(l) for _, u in ipairs(l) do local ok; src, ok = M.fix(src, u[1], u[2], u[3], u[4]); if ok then n = n + 1 end end end
  if bucket == "plain0" or bucket == "plain" then
    all(M.FIXED); all(M.HELD)
    src = src:gsub(M.WATER, "0.0")
  end
  if bucket == "plain0" or bucket == "all0" then all(M.NOLIGHT) end
  for _, name in ipairs(M.SET) do local v = set and set[name]; if type(v) == "number" then local ok; src, ok = M.fix(src, "float", name, num(v)); if ok then n = n + 1 end end end
  return src, n
end

-- the settings' switches of this frame's state, as sendFrame would send them; and one string of them
function M.record(st)
  local Gfx = require("src.colosseum.render.gfx.Gfx")
  if not pcall(Gfx.dummyImage) then return nil end -- (no graphics: a test)
  local set = {}
  local fake = { hasUniform = function(_, n) return inSet[n] == true end, send = function(_, n, v) if inSet[n] then set[n] = v end end }
  local sent, room = st.sent, st.roomSent
  st.sent, st.roomSent = {}, {}
  local ok, e = pcall(Gfx._sendFrame, fake, st)
  st.sent, st.roomSent = sent, room
  if not ok then M.lastError = tostring(e); return nil end
  local s = {}
  for i, n in ipairs(M.SET) do if type(set[n]) ~= "number" then M.lastError = "no " .. n; return nil end; s[i] = num(set[n]) end
  return set, table.concat(s, ",")
end

-- the same, kept until a setting changes (Gfx.changed) or the frame's targets do; looked at again now and then
local kept = {}
M.gen = 0
function M.changed() M.gen = M.gen + 1 end
function M.sig(st, wkey)
  if st.sig606 ~= nil then return st.sig606 or nil, st.set606 end
  local k = kept[wkey]
  if not k or k.gen ~= M.gen or k.n > 120 then
    local set, sig = M.record(st)
    k = { gen = M.gen, n = 0, set = set, sig = sig }
    kept[wkey] = k
  end
  k.n = k.n + 1
  st.sig606, st.set606 = k.sig or false, k.set
  return k.sig, k.set
end

-- droid607: FEWER, SMALLER SHADERS INSTEAD OF MORE. The plain variants made ten builds of six. Now the settings are written into the six
-- every frame needs anyway (standing, five skeleton sizes): a quarter less to build each (MEASURED cold, GLES: 510 -> 390 ms), two dozen
-- values less to send, and "all0" / "all" are not needed. On a phone the plain ones brought nothing either (its processor sends one more
-- shader its values: droid606 e1), so there the six are all; on a computer "plain0" / "plain" stay (the grass). Cold start, GLES: ten
-- scene shaders 6.8 s -> six 2.8 s. Only the FIRST set of settings of a session is written into the six: with another one (a row changed
-- in the menu) the shaders that take any setting are built, once, and serve from then on.
M.FOLD607 = true
M.first607 = {} -- by kind of target set (Gfx.warmKey): the settings written in
function M.phone607()
  return M.FOLD607 and M.usable() and require("src.colosseum.render.gfx.Gfx").caps().phone == true
end
-- the settings to write into a full variant (standing or skinned), or nil = none
function M.fold607(st, wkey)
  if not (M.FOLD607 and M.ON and st and st.ng and M.usable()) then return nil end
  local sig, set = M.sig(st, wkey)
  if not sig then return nil end
  local first = M.first607[wkey]
  if not first then first = sig; M.first607[wkey] = sig end
  if sig ~= first then return nil end
  return sig, set
end
local PAIR = { "plain0", "plain" }

-- may this model use a plain variant? Asked at every draw (a part's fields can change while the game runs: a mask or a reflection sent to
-- a shader without it is an error). Water: part.dt604 = false (GfxSurface.bind); only see-through parts can be water (GfxMatClass), so
-- such a part waits for its first draw
function M.model(m)
  if m.skin then return false end
  local parts = m.parts
  for i = 1, #parts do
    local p = parts[i]
    if p.layers or p.mask or p.env or p.sphere ~= 0 then return false end
    local w = p.dt604
    if w == false or (w == nil and (p.translucent or p.ngKind)) then return false end
  end
  return true
end

-- the bucket for this draw, or nil = the full shader
function M.pick(st, m)
  if not (M.ON and m and st.ng and st.mrt and st.cam) or m.skin then return nil end
  local t = st.pick606
  if not t then -- once a frame: which of the variants are there
    t = {}
    local D60 = require("src.colosseum.render.gfx.GfxDroid60")
    if D60.UNI and M.usable() and not M.phone607() then -- droid607: phone607
      local Gfx = require("src.colosseum.render.gfx.Gfx")
      local dark = (st.lightU and #st.lightU.loc or 0) == 0 and not st.spot
      for k, want in pairs({ plain = dark and "plain0" or "plain", all = dark and "all0" or "all" }) do
        if (k == "plain" or not M.FOLD607) and Gfx.hasVariant(want, st.mrt, st) and Gfx.frameVariant(want, st.mrt, st) then t[k] = want end -- droid607: FOLD607 (the standing shader is "all" itself)
      end
    end
    st.pick606 = t
  end
  local b = t.plain and M.model(m) and t.plain or t.all
  if b then M.stats.plain = M.stats.plain + 1 else M.stats.full = M.stats.full + 1 end
  return b
end

-- not through ANGLE / Direct3D (Xbox): a variant takes seconds to build there
function M.usable()
  if M._use == nil then
    local r = tostring(require("src.colosseum.render.gfx.Gfx").caps().renderer or "")
    M._use = not (r:find("ANGLE", 1, true) or r:find("Direct3D", 1, true))
  end
  return M._use
end
-- the buckets to build ahead for this state
function M.buckets(st) if not (M.ON and st and st.ng and st.mrt and M.usable()) or M.phone607() then return {} end; return M.FOLD607 and PAIR or M.BUCKETS end -- droid607: phone607, PAIR
-- once a frame: a set of settings whose variants are not there yet (a row changed in the menu): one a frame
function M.warm(st)
  if not (M.ON and st.ng and st.mrt and M.usable()) or M.phone607() then return end -- droid607: phone607
  local Gfx = require("src.colosseum.render.gfx.Gfx")
  if M.warmGen == M.gen and M.warmN and M.warmN > 0 then M.warmN = M.warmN - 1; return end
  M.warmGen, M.warmN = M.gen, 0
  if st.eff.shaderWarm == false then M.warmN = 60; return end
  local B4, flying = require("src.colosseum.render.gfx.GfxBuild4") -- hitch1: by the driver's own threads where it has them (nobody waits for these)
  for _, b in ipairs(M.FOLD607 and PAIR or M.BUCKETS) do if not Gfx.hasVariant(b, st.mrt, st) then -- droid607: PAIR
 if B4.ahead(b, st.mrt, st) == "flying" then flying = true else -- hitch1
 Gfx.variant(b, st.mrt, st); return end end end
  if flying then return end -- hitch1
  M.warmN = 60 -- (all there: looked at again after 60 frames)
end

-- GfxDroid60.uni: what such a shader "already holds"
function M.seed(sh, u) local b = M.shaders[sh]; if b == "plain0" or b == "plain" then for _, h in ipairs(M.HELD) do u[h.key] = h.v end end end

return M
