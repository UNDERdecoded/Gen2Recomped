-- e3ds25: Emerald 3DS's SPRITE FILTER (OPTIONS, settings.txt voxel_sprite_filter,
-- default off; 3410f93 ctr_voxel.c sSpriteSmooth, voxel_entities.c
-- DecodeSlotSmooth): the characters' and Pokemon's cards in the 3D world
-- sampled bilinearly so their pixels stay even with the camera tilted.
-- Upstream decodes each sprite slot for it: the picture one texel in from its
-- cell's edge (a sample at the edge mixes in its own cell's, never the
-- neighbour's), the ring round the outline bled with the outline's own colours
-- (the edge mixes with them, not with a clear texel's black), and the cards'
-- alpha test at a half (ours: the world shader's discard below 0.5 already).
-- Here each frame a card shows is copied once into a little canvas of its own
-- (the frame + a one-texel gutter, bled on the GPU, LINEAR), and the card
-- samples that; nothing changes while the filter is off.
-- A/B: E3DS_SPRITEFILTER25=0|1 pins the row.
local V = ...

local SpriteFilter = {}
SpriteFilter.KEY, SpriteFilter.DEFAULT = "spritefilter", "off"

local floor, min, max, abs = math.floor, math.min, math.max, math.abs

function SpriteFilter.on()
  local env = os.getenv("E3DS_SPRITEFILTER25")
  if env then return env ~= "0" end
  local options = V.mod and V.mod.options
  local value = options and options.get and options:get(SpriteFilter.KEY)
  return (value or SpriteFilter.DEFAULT) == "on"
end

local BLEED = [[
uniform vec4 rect;      // the frame in the sheet: u0, v0, u1, v1
uniform vec2 texel;     // one source texel in uv
vec4 at(Image t, vec2 uv) {
  if (uv.x < rect.x || uv.y < rect.y || uv.x > rect.z || uv.y > rect.w) return vec4(0.0);
  return Texel(t, uv);
}
vec4 effect(vec4 color, Image t, vec2 uv, vec2 screen) {
  vec4 s = at(t, uv);
  if (s.a >= 0.5) return vec4(s.rgb, 1.0);
  vec3 sum = vec3(0.0);
  float n = 0.0;
  for (int dy = -1; dy <= 1; dy++) {
    for (int dx = -1; dx <= 1; dx++) {
      vec4 q = at(t, uv + vec2(float(dx), float(dy)) * texel);
      if (q.a >= 0.5) { sum += q.rgb; n += 1.0; }
    }
  }
  if (n > 0.0) return vec4(sum / n, 0.0);
  return vec4(0.0);
}
]]

local shader, shaderFailed
local function bleedShader()
  if shader or shaderFailed then return shader end
  local ok, s = pcall(love.graphics.newShader, BLEED)
  if ok then shader = s else shaderFailed = true V.log("sprite filter shader failed: %s", tostring(s)) end
  return shader
end

local cache = setmetatable({}, { __mode = "k" })
SpriteFilter.built = 0

-- the frame (qx, qy, qw, qh) of `img` with its gutter, bled, LINEAR; or nil
function SpriteFilter.canvasOf(img, qx, qy, qw, qh)
  if qw < 1 or qh < 1 or qw > 256 or qh > 256 then return nil end
  local per = cache[img]
  if not per then per = {} cache[img] = per end
  local key = qx .. "," .. qy .. "," .. qw .. "," .. qh
  local hit = per[key]
  if hit ~= nil then return hit or nil end
  per[key] = false
  local sh = bleedShader()
  if not sh then return nil end
  local iw, ih = img:getDimensions()
  local okC, cv = pcall(love.graphics.newCanvas, qw + 2, qh + 2, { dpiscale = 1 })
  if not okC then return nil end
  local mesh = love.graphics.newMesh({
    { 0, 0, (qx - 1) / iw, (qy - 1) / ih },
    { qw + 2, 0, (qx + qw + 1) / iw, (qy - 1) / ih },
    { qw + 2, qh + 2, (qx + qw + 1) / iw, (qy + qh + 1) / ih },
    { 0, qh + 2, (qx - 1) / iw, (qy + qh + 1) / ih } }, "fan", "static")
  mesh:setTexture(img)
  love.graphics.push("all")
  local okD, err = pcall(function()
    love.graphics.origin()
    love.graphics.setCanvas(cv)
    love.graphics.clear(0, 0, 0, 0)
    if love.graphics.setDepthMode then love.graphics.setDepthMode() end
    love.graphics.setBlendMode("replace")
    love.graphics.setColor(1, 1, 1, 1)
    sh:send("rect", { qx / iw, qy / ih, (qx + qw) / iw, (qy + qh) / ih })
    sh:send("texel", { 1 / iw, 1 / ih })
    love.graphics.setShader(sh)
    love.graphics.draw(mesh)
  end)
  love.graphics.pop()
  mesh:release()
  if not okD then V.log("sprite filter copy failed: %s", tostring(err)) return nil end
  cv:setFilter("linear", "linear")
  per[key] = cv
  SpriteFilter.built = SpriteFilter.built + 1
  return cv
end

-- every card this frame onto its smooth copy (same place on screen: the frame
-- inside the gutter; a mirrored card stays mirrored)
function SpriteFilter.apply(cards)
  if not (cards and cards[1]) or not SpriteFilter.on() then return 0 end
  local n = 0
  for _, c in ipairs(cards) do
    local img = c.img
    if img and img.getDimensions and not c.smooth25 then
      local iw, ih = img:getDimensions()
      local mirror = c.u0 > c.u1
      local ua, ub = min(c.u0, c.u1), max(c.u0, c.u1)
      local qx, qy = floor(ua * iw + 0.5), floor(c.v0 * ih + 0.5)
      local qw, qh = floor(ub * iw + 0.5) - qx, floor(c.v1 * ih + 0.5) - qy
      local cv = SpriteFilter.canvasOf(img, qx, qy, qw, qh)
      if cv then
        local W, H = qw + 2, qh + 2
        local u0, u1 = 1 / W, (qw + 1) / W
        if mirror then u0, u1 = u1, u0 end
        c.img, c.u0, c.u1, c.v0, c.v1 = cv, u0, u1, 1 / H, (qh + 1) / H
        c.smooth25 = true
        n = n + 1
      end
    end
  end
  SpriteFilter.lastCount = n
  return n
end

-- after an import / reload the sheets are new images: the weak keys let the
-- old copies go; this drops them at once
function SpriteFilter.reset() cache = setmetatable({}, { __mode = "k" }) end

return SpriteFilter
