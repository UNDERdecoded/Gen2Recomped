-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro1): THE SHADOW LOOK for SHADOW MEWTWO and SHADOW MEW, in the style of XD's Shadow
-- Lugia (docs/colosseum/CPLUS_INTRO.md 1). XD repaints Lugia (row 0x1A1 pkx_darklugia, src/xd/Xd28Dark.lua): the hue
-- moves toward violet, the saturation drops, the light-to-dark structure stays, the accents (back plates) go darker and
-- bluer, and a red eye flare is added (src/xd/Xd39Xlu16.lua). We can't repaint disc textures, so this does the same at
-- run time as a GRADIENT MAP over the Pokemon's own render:
--   * the model is drawn into its own colour canvas (sharing the scene's depth, so the scene still hides it);
--   * the composite pass maps each pixel's lightness through a three-stop BODY ramp, and pixels with a strong colour of their
--     own near the species' accent hue through a second ACCENT ramp;
--   * an inner rim light and an outer animated AURA of wisps (the Shadow aura) come from the silhouette's alpha;
--   * `amount` 0..1 fades from the normal colours; `sweep` (0..1) lets the change climb up the body from the feet
--     (ACT 2's conversion: the screen-space band between the actor's feet and head rows).
-- Reusable: M.look(species) / M.shader() / M.composite(...) need only a canvas. Original code and colours. -- cpintro1

local M = {}
M.stats = { composites = 0, shaderFails = 0 }

local function hex(s)
  local r, g, b = s:match("#?(%x%x)(%x%x)(%x%x)")
  return { tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255 }
end
M.hex = hex

-- the two looks (doc table 1). accentHue: 0..1 (HSV hue) of the parts that take the accent ramp; accentTol its half width.
M.LOOKS = {
  [150] = { name = "Shadow Mewtwo",
    -- cpintro3: darker and more violet (was #120A1C / #4A3A63 / #9C8BB8: the pale body only went slightly dimmer; XD's
    -- darklugia takes Lugia's white to about a quarter of its brightness, grey-violet), the tail / belly a deep indigo
    body = { hex("#08050F"), hex("#261840"), hex("#574483") },
    accent = { hex("#07051A"), hex("#1E1754"), hex("#4A3CA0") },
    accentHue = 0.77, accentTol = 0.14, accentSat = 0.16,
    rim = hex("#7A3CFF"), eye = hex("#FF2A2A"), aura = 1.0 },
  [151] = { name = "Shadow Mew",
    body = { hex("#180712"), hex("#5C2648"), hex("#A86A92") }, -- cpintro3: a step darker (was #1C0812 / #6E2F55 / #C58BB0)
    accent = { hex("#04161A"), hex("#0F4F55"), hex("#4FA3A0") },
    accentHue = 0.58, accentTol = 0.10, accentSat = 0.22,
    rim = hex("#FF3CB4"), eye = hex("#FF2A2A"), aura = 0.9,
    eyeWhite = 0.75, eyeGlowK = 0.45, -- cpintro4: Mew keeps a dusty eye white (CpiSkin.mapEyeGrid) and a softer iris glow
    irisFull = 4 }, -- cpintro5: Mew's eye texture rebuilt at 4x with a whole red iris disc, ring, pupil, small highlight (CpiSkin.mapEyeIris)
}
function M.look(species) return M.LOOKS[species] end

-- pure helpers (tests): the ramp the shader evaluates, and the HSV hue it tests
function M.ramp(stops, l)
  l = math.max(0, math.min(1, l))
  local a, b, k
  if l < 0.5 then a, b, k = stops[1], stops[2], l * 2 else a, b, k = stops[2], stops[3], (l - 0.5) * 2 end
  return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k }
end
function M.hue(r, g, b)
  local mx, mn = math.max(r, g, b), math.min(r, g, b)
  local d = mx - mn
  if d < 1e-6 then return 0, 0 end
  local h
  if mx == r then h = ((g - b) / d) % 6 elseif mx == g then h = (b - r) / d + 2 else h = (r - g) / d + 4 end
  return h / 6, (mx > 0) and d / mx or 0
end
-- the CPU version of one pixel (tests; the shader below is the same formula)
function M.mapPixel(look, r, g, b, amount)
  local l = 0.30 * r + 0.59 * g + 0.11 * b
  local h, s = M.hue(r, g, b)
  local dh = math.abs(h - look.accentHue); dh = math.min(dh, 1 - dh)
  local acc = (s > look.accentSat and dh < look.accentTol) and 1 or 0
  local c = acc > 0 and M.ramp(look.accent, l) or M.ramp(look.body, l)
  amount = amount or 1
  return r + (c[1] - r) * amount, g + (c[2] - g) * amount, b + (c[3] - b) * amount
end

M.SRC = [[
uniform vec3 body0; uniform vec3 body1; uniform vec3 body2;
uniform vec3 acc0; uniform vec3 acc1; uniform vec3 acc2;
uniform vec3 rimCol;
uniform float accHue; uniform float accTol; uniform float accSat;
uniform float amount; uniform float auraK; uniform float time;
uniform vec2 texel; uniform float auraR;
uniform vec2 sweepRows; // the screen-space rows (0..1, y down) of the feet and the head; the change climbs feet -> head
uniform float sweep;
uniform float skinMode; // cpintro2
uniform float eyeGlow; // cpintro3: the red eye glow (0..1), found on the canvas itself: the Shadow skin's red iris texels
// cpintro3: how much a canvas pixel is a red Shadow iris (the skin's only strongly red texels: red well above green / blue)
float eyeness(vec4 c) { float m = max(c.g, c.b); return c.a * smoothstep(0.22, 0.45, c.r - m) * (1.0 - smoothstep(0.32, 0.55, m / max(c.r, 0.001))); }
vec3 ramp3(vec3 a, vec3 b, vec3 c, float l) { return l < 0.5 ? mix(a, b, l * 2.0) : mix(b, c, l * 2.0 - 1.0); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y); }
vec4 effect(vec4 colour, Image tex, vec2 uv, vec2 sc)
{
  vec4 o = Texel(tex, uv);
  // the silhouette's neighbourhood (8 taps): outer aura + inner rim
  float a = 0.0;
  float rr = auraR * (0.8 + 0.4 * vn(uv * 40.0 + vec2(0.0, -time * 2.0)));
  a += Texel(tex, uv + texel * vec2( rr, 0.0)).a; a += Texel(tex, uv + texel * vec2(-rr, 0.0)).a;
  a += Texel(tex, uv + texel * vec2(0.0,  rr)).a; a += Texel(tex, uv + texel * vec2(0.0, -rr)).a;
  a += Texel(tex, uv + texel * vec2( rr,  rr) * 0.7).a; a += Texel(tex, uv + texel * vec2(-rr,  rr) * 0.7).a;
  a += Texel(tex, uv + texel * vec2( rr, -rr) * 0.7).a; a += Texel(tex, uv + texel * vec2(-rr, -rr) * 0.7).a;
  // the wisps: rising noise, stretched upward (sc rows grow downward, so -time scrolls up)
  vec2 wp = uv / texel / 90.0;
  float wisp = vn(vec2(wp.x * 3.0, wp.y * 1.2 + time * 1.4)) * 0.65 + vn(vec2(wp.x * 7.0, wp.y * 2.5 + time * 2.3)) * 0.35;
  // the climbing change: rows below the front (feet side) are converted
  float row = uv.y;
  float front = mix(sweepRows.x, sweepRows.y, sweep);
  float band = (sweepRows.x > sweepRows.y) ? smoothstep(front - 0.03, front + 0.03, row) : 1.0;
  float k = amount * band;
  float outer = clamp(a * 0.125 - o.a, 0.0, 1.0);
  float auraA = outer * k * auraK * smoothstep(0.25, 0.85, wisp) * 1.6;
  // cpintro3: the eye glow sits ON the eyes (a halo of 8 taps + a short anamorphic streak of 4), hidden with them
  float glowA = 0.0; float core = 0.0;
  if (skinMode > 0.5 && eyeGlow > 0.01) {
    float gr = auraR * 1.7;
    float hl = eyeness(Texel(tex, uv + texel * vec2( gr, 0.0))) + eyeness(Texel(tex, uv + texel * vec2(-gr, 0.0)))
      + eyeness(Texel(tex, uv + texel * vec2(0.0,  gr))) + eyeness(Texel(tex, uv + texel * vec2(0.0, -gr)))
      + eyeness(Texel(tex, uv + texel * vec2( gr,  gr) * 0.7)) + eyeness(Texel(tex, uv + texel * vec2(-gr,  gr) * 0.7))
      + eyeness(Texel(tex, uv + texel * vec2( gr, -gr) * 0.7)) + eyeness(Texel(tex, uv + texel * vec2(-gr, -gr) * 0.7));
    float st = (eyeness(Texel(tex, uv + texel * vec2(gr * 2.6, 0.0))) + eyeness(Texel(tex, uv + texel * vec2(-gr * 2.6, 0.0)))) * 0.5
      + (eyeness(Texel(tex, uv + texel * vec2(gr * 5.0, 0.0))) + eyeness(Texel(tex, uv + texel * vec2(-gr * 5.0, 0.0)))) * 0.22;
    core = eyeness(o) * eyeGlow * amount;
    glowA = clamp(hl * 0.125 * 0.9 + st * 0.6, 0.0, 1.0) * eyeGlow * amount * (0.88 + 0.12 * sin(time * 7.0));
  }
  vec3 glowCol = vec3(1.0, 0.14, 0.09);
  if (o.a < 0.02) {
    float aA = clamp(auraA, 0.0, 0.9);
    vec3 cA = rimCol * (1.2 + wisp);
    if (glowA > 0.0) { float al = aA + glowA * 0.8 * (1.0 - aA); return vec4((cA * aA + glowCol * 1.3 * glowA * 0.8 * (1.0 - aA)) / max(al, 0.001), al); }
    return vec4(cA, aA);
  }
  float l = dot(o.rgb, vec3(0.30, 0.59, 0.11));
  float mx = max(o.r, max(o.g, o.b)); float mn = min(o.r, min(o.g, o.b)); float d = mx - mn;
  float s = mx > 0.0 ? d / mx : 0.0;
  float h = 0.0;
  if (d > 0.0001) {
    if (mx == o.r) h = mod((o.g - o.b) / d, 6.0); else if (mx == o.g) h = (o.b - o.r) / d + 2.0; else h = (o.r - o.g) / d + 4.0;
    h /= 6.0;
  }
  float dh = abs(h - accHue); dh = min(dh, 1.0 - dh);
  float acc = smoothstep(accSat, accSat + 0.12, s) * (1.0 - smoothstep(accTol * 0.7, accTol, dh));
  vec3 sh = mix(ramp3(body0, body1, body2, l), ramp3(acc0, acc1, acc2, l), acc);
  float inner = clamp(1.0 - a * 0.125, 0.0, 1.0);
  sh += rimCol * inner * 1.3;
  sh += rimCol * 0.10 * wisp; // the darkness breathes over the body
  // the conversion front glows as it climbs
  float edge = (sweepRows.x > sweepRows.y && sweep < 0.999) ? (1.0 - smoothstep(0.0, 0.05, abs(row - front))) * amount : 0.0;
  vec3 col = mix(o.rgb, sh, k) + rimCol * edge * 1.5;
  if (skinMode > 0.5) { // cpintro2: the canvas already holds the Shadow skin (CpiSkin): keep it, add the rim and the breath;
    // the climbing change masks it (the normal model is drawn underneath)
    vec3 sk = o.rgb + rimCol * inner * 1.1 * amount + rimCol * 0.06 * wisp * amount + rimCol * edge * 1.5;
    sk = mix(sk, vec3(1.0, 0.22, 0.16), core * 0.35) + glowCol * glowA * 0.7; // cpintro3: hot iris core + its glow
    return vec4(sk, o.a * band);
  }
  return vec4(col, o.a);
}
]]

local shader = nil
function M.shader()
  if shader == nil then
    local ok, sh = pcall(love.graphics.newShader, M.SRC)
    shader = ok and sh or false
    if not ok then M.stats.shaderFails = M.stats.shaderFails + 1; print("cpintro1 shadow shader: " .. tostring(sh)) end
  end
  return shader or nil
end

-- draw `canvas` (the actor alone, transparent elsewhere) over the current target through the look.
-- o = { amount, time, sweep, feetRow, headRow, auraPx }
function M.composite(canvas, look, o)
  local sh = M.shader()
  local g = love.graphics
  if not (sh and look) then g.setColor(1, 1, 1, 1); g.draw(canvas); return false end
  local w, h = canvas:getDimensions()
  g.setShader(sh)
  sh:send("body0", look.body[1]); sh:send("body1", look.body[2]); sh:send("body2", look.body[3])
  sh:send("acc0", look.accent[1]); sh:send("acc1", look.accent[2]); sh:send("acc2", look.accent[3])
  sh:send("rimCol", look.rim)
  sh:send("accHue", look.accentHue); sh:send("accTol", look.accentTol); sh:send("accSat", look.accentSat)
  sh:send("amount", o.amount or 1); sh:send("auraK", look.aura or 1); sh:send("time", o.time or 0)
  sh:send("texel", { 1 / w, 1 / h }); sh:send("auraR", o.auraPx or math.max(3, h / 140))
  sh:send("sweepRows", { o.feetRow or 0, o.headRow or 0 }); sh:send("sweep", o.sweep or 1)
  sh:send("skinMode", o.skin and 1 or 0) -- cpintro2
  sh:send("eyeGlow", (o.eye or 0) * (look.eyeGlowK or 1)) -- cpintro3; cpintro4: per-look strength (Mew's big iris smeared)
  g.setColor(1, 1, 1, 1)
  g.setBlendMode("alpha")
  g.draw(canvas)
  g.setShader()
  M.stats.composites = M.stats.composites + 1
  return true
end

return M
