-- Voxel world mode: the 3D pass -- shader, depth buffer and camera.
--
-- World space is world PIXELS, so every coordinate the 2D paths already
-- compute drops straight in with no unit conversion:
--
--   +X  map east   (world-pixel x)
--   +Y  up         (0 is the ground plane)
--   +Z  map south  (world-pixel y)
--
-- A character at rest faces +Z, i.e. toward a camera parked to the south,
-- which is what "facing down" means in the 2D game -- and a character card
-- is drawn in exactly that pose, leaning back rather than yawing.
--
-- The camera orbits the view centre at Voxel.angle: 0 is straight down
-- (what the flat 2D view already is) and 50 degrees leans toward the
-- horizon. Distance and field of view are tied to Voxel.FOCAL, which is the
-- same constant Tilt projects with, so a given angle frames the world
-- identically in both modes -- switching between them changes the geometry,
-- not the framing.
--
-- Every GPU object is pcall-guarded and `available()` reports the result:
-- headless test runs and any driver without depth-canvas support fall back
-- to the existing tilt/flat paths rather than erroring.

-- the mod namespace (see main.lua): V.require loads a sibling module
local V = ...
local ShaderState=V.require("ShaderState")

local Mat4 = V.require("Mat4")
local MeshBounds = V.require("MeshBounds")
local Voxel = V.require("VoxelState")
local ShadowMap = V.require("ShadowMap")
local VoxelGrid = V.require("VoxelGrid")
local WorldCurve = V.require("WorldCurve")
local Sky = V.require("Sky")
local DayNight = V.require("DayNight")
local GlassMask = V.require("GlassMask")
local PixelCanvas = V.require("PixelCanvas")

local Voxel3D = {}

-- Vertex format shared by terrain chunks and character models: a position,
-- the map-canvas / sprite-sheet pixel it samples, and a per-vertex darken
-- factor that gives a face its angle to the sun without a normal or a
-- light uniform. Cast shadows are a separate thing entirely -- see
-- ShadowMap, which the pixel shader below samples on top of this.
Voxel3D.FORMAT = {
  { "VertexPosition", "float", 3 },
  { "VertexTexCoord", "float", 2 },
  { "VertexShade", "float", 1 },
}

-- Face shading by direction id: top faces stay
-- full brightness, sides step down so an extruded block reads as solid
-- instead of a flat sticker, and the faces turned away from the sun are
-- darkest. The sun hangs in the SOUTHEAST (see ShadowMap), so south and
-- east are the lit flanks and north and west the shaded ones -- east and
-- west used to share one value back when the sun sat due northwest and the
-- two were symmetric about it.
--
-- This is still worth baking even now that the shadow pass throws real
-- shadows: a face turned away from the sun is dark because of its ANGLE,
-- which no shadow map measures, and the two compound the way they should
-- -- an away-facing wall that is also occluded goes darker still.
Voxel3D.FACE_SHADE = {
  [1] = 0.84,   -- +X east (toward the sun)
  [2] = 0.72,   -- -X west (away)
  [3] = 1.00,   -- +Y up
  [4] = 0.55,   -- -Y down
  [5] = 0.90,   -- +Z south (toward the camera, and toward the sun)
  [6] = 0.68,   -- -Z north (away)
}

local SHADER = [[
  varying float vShade;
  varying vec3 vSun;          // this fragment's place in the sun's view
  // HOW FAR THIS VERTEX STOOD ABOVE THE MIRROR PLANE, before it was
  // reflected in it -- see `mirror` below and Voxel3D.beginPlanar.
  //
  // Declared unconditionally rather than behind a compile flag, because the
  // planar pass is a per-FRAME decision while the shader is compiled once
  // per session: a second variant would double the compile surface -- and
  // the number of drivers that can refuse one -- to save a single
  // interpolated float on a stage that already carries four. It is inert on
  // every ordinary draw (with `mirror.x` at 0 nothing reads it), so Gen 1,
  // Gen 2 and Prism, which never open a planar pass, are shaded by exactly
  // the instructions they were before it existed.
  //
  // PRECISION IS STATED, not defaulted, for the reason the water shader's
  // own header gives at length: GLSL ES defaults the fragment stage to
  // mediump and the vertex stage to highp, and it REFUSES TO LINK a name the
  // two stages qualify differently -- which is not a wrong picture but no
  // scene shader at all, and this mod's whole 3D pass with it.
  varying LOVE_HIGHP_OR_MEDIUMP float vAbove;
  // ...and the plane itself, declared OUT HERE rather than inside the vertex
  // block because BOTH stages read it: the vertex stage flips the geometry
  // in it, the fragment stage clips on it. Same precision rule as the
  // varying above, and the same consequence for getting it wrong.
  uniform LOVE_HIGHP_OR_MEDIUMP vec2 mirror;
#ifdef VOXEL_GRID
  // model space, one unit per voxel -- see VoxelGrid. Precision matters
  // here in a way it does not for a colour: the seam is the FRACTIONAL
  // part of a coordinate that runs to a few thousand across a big route,
  // so a mediump varying would quantise the fraction away entirely.
  varying LOVE_HIGHP_OR_MEDIUMP vec3 vGrid;
#endif
#ifdef VERTEX
  uniform mat4 vp;
  uniform mat4 model;
  uniform mat4 sunModel;      // where the SUN sees this vertex (see below)
  uniform mat4 sunVP;         // world -> the shadow map's unit cube
  uniform vec3 eye;
  uniform float pull;
  uniform vec3 curve;         // xy = the focus in world XZ, z = k; 0 = off
  // THE PLANAR REFLECTION PASS reads `mirror` (declared at the top of this
  // shader, because the fragment stage clips on it too): x = 0 off, 1 on;
  // y = the plane's world Y.
  //
  // THE MIRRORED FRAME IS DRAWN BY REFLECTING THE GEOMETRY, not by
  // reflecting the camera. The two are the same picture on a flat world and
  // they are NOT the same picture under the world curve, which is the one
  // this mode draws. The bend drops a vertex by the square of its column's
  // distance from the focus (below), so it is a function of world XZ alone:
  // reflecting a vertex's Y leaves its XZ exactly where it was, and the
  // bend that then rides on top is the SAME displacement the real geometry
  // took. A reflected CAMERA would instead bend a world that is already
  // upside down, where the drop pulls a reflection further from the surface
  // the further it stands from the eye -- the far bank sliding out of its
  // own reflection.
  //
  // So: reflect in the FLAT world, then bend. That is the identical rule
  // the water shader keeps for what it reflects (see Water's SHADER_SRC --
  // the reflection is taken with the flat view ray about the flat normal,
  // and only the MARCH walks the world as drawn), and written this way the
  // two cannot drift apart, because they are now the same sentence.
  attribute float VertexShade;
#ifdef STAMP_INSTANCES
  attribute vec3 StampOffset;
#endif
  vec4 position(mat4 transform_projection, vec4 vertex_position) {
#ifdef STAMP_INSTANCES
    vertex_position.xyz += StampOffset;
#endif
#ifdef VOXFIX_NO_SHADE
    // voxfix1: fallback for a driver whose self-test showed the custom
    // VertexShade attribute reading 0 (a black world): flat faces, real colour
    vShade = 1.0;
#else
    vShade = VertexShade;
#endif
#ifdef VOXEL_GRID
    // MODEL space, deliberately: every mesh here is built a unit per
    // voxel in its own frame, so the seams ride the model however it is
    // posed rather than the world's grid sliding across a leaning sprite
    vGrid = vertex_position.xyz;
#endif
    vec4 w = model * vertex_position;
    // ...and reflected in the water plane, for the length of the planar
    // pass. ABOVE the shadow lookup deliberately: the sun lit the world the
    // right way up, and the reflection of a lit thing is that lit thing seen
    // in a mirror -- so the lookup has to go on asking where the UPRIGHT
    // vertex stood. That is the same reason the character lean asks with
    // `sunModel` rather than `model` two lines below.
    //
    // `vAbove` is the signed height the vertex had BEFORE the flip, and it
    // is what the fragment stage clips on: anything that was UNDER the water
    // is not in the water's reflection, and mirrored it comes up ABOVE the
    // plane and shows through the surface as a drowned copy of the lake bed.
    // IN-GAME: the sea floor under Lilycove's harbour, and the two-pixel lip
    // the water class recesses every shoreline into.
    vAbove = w.y - mirror.y;
    if (mirror.x > 0.5) {
      w.y = 2.0 * mirror.y - w.y;
    }
    // The shadow lookup runs off `sunModel`, not `model`. For terrain the
    // two are the same matrix, but a character is drawn as a slab LEANING
    // back by the camera's pitch -- a trick played on the viewer, which
    // the sun never saw: it lit the upright card. Looking up with the
    // leaned position asks whether the sun reached a place the figure is
    // not, and since the lean tips the body north and shadows now fall
    // north, every sprite's own card fell across its front. Looking up
    // with the card's position asks the question the sun actually
    // answered. (The pull below is excluded for the same reason: it is a
    // depth trick aimed at the camera's own buffer.)
    vSun = (sunVP * (sunModel * vertex_position)).xyz;
    // The curved world (see WorldCurve): drop every vertex by the square
    // of how far its column stands from the camera's focus. Applied AFTER
    // the shadow lookup above and clear of the wireframe's model space, so
    // both are worked out on the flat world and the bend carries them
    // along -- which is why neither has to know this exists. Along Y only,
    // so a column moves as one piece: the world tips away and the
    // buildings standing on it stay upright.
    if (curve.z > 0.0) {
      vec2 cd = w.xz - curve.xy;
      w.y -= dot(cd, cd) * curve.z;
    }
    // camera-ward pull: move the vertex along ITS OWN ray to the eye.
    // This is a pure depth bias -- the projection of a point moved along
    // its eye ray is bit-identical, so there is no screen drift at all.
    // (An earlier CPU version translated along the central view axis,
    // which preserved only the screen centre and made off-centre sprites
    // and grass swim against the ground while the camera scrolled.)
    if (pull > 0.0) {
      w.xyz += normalize(eye - w.xyz) * pull;
    }
    return vp * w;
  }
#endif
#ifdef PIXEL
  uniform Image sunMap;
  uniform float sunDark;      // how far into black a shadow goes; 0 = off
  uniform float sunBias;
  uniform vec2 sunTexel;

  // the two-channel pack ShadowMap writes: high byte, then low
  float sunDepth(vec2 uv) {
    vec4 c = Texel(sunMap, uv);
    return c.r + c.g * (1.0 / 255.0);
  }

  // 1.0 in full sun, 1.0 - sunDark in full shadow. Four taps half a texel
  // out on the diagonals: a 2x2 box filter, which is what turns the
  // shadow map's texel staircase into a one-pixel soft edge.
  float sunlight(vec3 p) {
    if (sunDark <= 0.0) return 1.0;
    // outside the sun's frustum nothing was recorded, so nothing occludes
    if (p.x < 0.0 || p.x > 1.0 || p.y < 0.0 || p.y > 1.0 || p.z > 1.0) {
      return 1.0;
    }
    // Ease the shadows off at the frustum's rim. The map covers the ground
    // the camera can see out to a cap, and past the low rungs -- 75 degrees
    // especially -- the horizon is further than any box worth paying for.
    // Without this the covered region simply ENDS, drawing a hard line
    // across the middle distance where every shadow stops at once; with it
    // the far field just loses them, which reads as distance.
    vec2 e = min(p.xy, 1.0 - p.xy);
    float edge = smoothstep(0.0, 0.06, min(e.x, e.y));
    if (edge <= 0.0) return 1.0;
    float z = p.z - sunBias;
    float lit = step(z, sunDepth(p.xy + sunTexel * vec2(-0.5, -0.5)))
              + step(z, sunDepth(p.xy + sunTexel * vec2( 0.5, -0.5)))
              + step(z, sunDepth(p.xy + sunTexel * vec2(-0.5,  0.5)))
              + step(z, sunDepth(p.xy + sunTexel * vec2( 0.5,  0.5)));
    return 1.0 - sunDark * edge * (1.0 - lit * 0.25);
  }

#ifdef VOXEL_GRID
  uniform float gridDark;     // how far toward black a seam pulls; 0 = off
  uniform float gridWidth;    // seam width, in display pixels

  // How much of this fragment a voxel seam covers, 0 to 1.
  float voxelSeam(vec3 p) {
    // how much of `p` this fragment spans on screen, per axis: the
    // conversion from model units to display pixels, measured rather than
    // derived, so it holds under any camera pitch or zoom
    vec3 w = fwidth(p);
    vec3 d = abs(fract(p + 0.5) - 0.5);      // distance to the nearest plane
    // The axis a face does not vary along is that face's own normal, and
    // its distance is a constant zero -- take it at face value and every
    // face floods solid. Push those axes out of reach instead of dividing
    // by their zero.
    vec3 live = step(1e-4, w);
    vec3 px = d / max(w, vec3(1e-6)) + (1.0 - live) * 1e6;
    float near = min(min(px.x, px.y), px.z);
    // Fade out where a voxel is too small to hold a line. Survey zoom
    // draws a world pixel at about a display pixel, and a wall seen nearly
    // edge-on squashes one to nothing at any zoom -- either way the seams
    // land closer together than they are wide, and drawn anyway they stop
    // being a wireframe and become a flat 45% dimming of the whole scene.
    // The tightest axis decides, which is the honest test of whether the
    // grid can be resolved at all.
    float span = 1.0 / max(max(w.x, max(w.y, w.z)), 1e-6);
    float fade = clamp((span - 2.0) * 0.5, 0.0, 1.0);
    // the textbook antialiased line: solid within the half-width, fading
    // over the one pixel outside it
    return fade * clamp(gridWidth * 0.5 + 0.5 - near, 0.0, 1.0);
  }
#endif

  uniform vec3 ghostColor;    // the flat silhouette colour
  uniform float ghost;        // 0 = shade normally, 1 = flatten to it
  uniform vec3 dayTint;       // the hour's light on the world; 1,1,1 = noon
  uniform Image glassMask;    // opaque where the atlas texel is window glass
  uniform vec2 glassSize;     // the mask's dimensions: tc -> atlas texels
  uniform float glassNight;   // 0 = daylight .. 1 = the lamps are on
  uniform float glassPhase;   // the glint's phase: advances with TRAVEL
  uniform float glassGlint;   // and its strength: 0 while standing still
  uniform float glassOn;      // 0 for sprite-sheet draws (see Voxel3D.glass)

  vec4 effect(vec4 color, Image tex, vec2 tc, vec2 sc) {
    // THE MIRROR'S CLIP PLANE. Only what stood ABOVE the water is in the
    // water, so everything that stood below it is thrown away here rather
    // than drawn upside down into the reflection -- where, flipped, it would
    // come up above the plane and read as terrain showing THROUGH the
    // surface. Done as a fragment discard rather than a real clip plane
    // because gl_ClipDistance is a desktop-GL feature LOVE does not expose
    // and GLES has no equivalent at all; the cost is that a clipped triangle
    // is still rasterised, which on the one extra pass this runs in is a
    // fill-rate saving forgone rather than a correctness problem.
    //
    // The slack is a quarter of a world pixel: the surface's own quad is
    // exactly AT the plane, and a shoreline tile that shares its height must
    // not flicker in and out of its reflection on interpolation error. That
    // is the same quarter-pixel Voxel3D.SHADOW_EPS already calls "float
    // above the ground to dodge z-fighting" -- borrowed rather than
    // re-tuned, because it is the same question.
    //
    // IN-GAME: the bridge over the water on Route 104, where the deck
    // stands about eighteen pixels over a sheet whose own bank is level
    // with it.
    if (mirror.x > 0.5 && vAbove < -0.25) discard;
    vec4 p = Texel(tex, tc);
    // sprite sheets key GB OBJ color 0 to alpha 0; discarding rather than
    // blending keeps those texels out of the depth buffer, so a model never
    // carves a transparent hole out of whatever stands behind it
    if (p.a < 0.5) discard;
    // the hour's tint multiplies like the sun terms do: it is LIGHT, the
    // same warm or moonlit cast on every surface, not a palette swap
    vec3 rgb = p.rgb * vShade * sunlight(vSun) * dayTint;
#ifdef VOXEL_GRID
    // darken what is there rather than painting a colour, so a seam across
    // dark grass and one across a white roof each stay in their own palette
    rgb *= 1.0 - gridDark * voxelSeam(vGrid);
#endif
    // WINDOW GLASS, marked per atlas texel by the mask (see GlassMask).
    // By day a thin diagonal glint crosses the panes WHILE THE VIEW MOVES
    // -- the phase is fed by the camera's own travel and the strength dies
    // within a beat of standing still, because a reflection is something
    // the viewpoint does: still camera, still glass. It lifts the texel
    // toward sky-white and leaves the art visible through it. After dark
    // the pane is LIT: the texel's own shine pattern carried into a warm
    // lamp colour, replacing the shaded answer above -- so a lit window
    // ignores the sun, every shadow and the hour's tint, exactly as a
    // window with a lamp behind it does.
    // glassOn gates the whole thing per DRAW: the mask is shaped like the
    // tileset atlas, and only meshes textured FROM that atlas may consult
    // it -- a character samples its own sprite sheet, whose coordinates
    // land on the mask's pane rectangles by accident and would stripe the
    // cast with lamplight at night.
    float glass = Texel(glassMask, tc).a * glassOn;
    if (glass > 0.0) {
      // the sweep lives in the PANE's own space (atlas texels), not the
      // screen's: a pattern anchored to the screen has the world sliding
      // through it at zoom speed whenever the camera pans, which strobed --
      // worst where the pan and the phase ran opposite ways. Anchored to
      // the glass, panning moves nothing; only the phase does, a fraction
      // of a texel per step, the same in every walking direction.
      float sweep = sin(tc.x * glassSize.x * 0.8 - glassPhase);
      float glint = pow(max(sweep, 0.0), 20.0) * 0.55 * glassGlint;
      vec3 pane = mix(rgb, vec3(0.93, 0.97, 1.0), glint * glass);
      float shine = dot(p.rgb, vec3(0.299, 0.587, 0.114));
      vec3 lamp = vec3(1.0, 0.84, 0.5) * (0.5 + 0.55 * shine);
      rgb = mix(pane, lamp, glassNight * glass);
    }
    // The hidden player is a SHAPE, not a dimmed picture of itself. Tinting
    // through `color` could only multiply the sprite's own pixels, which
    // darkens each one by its own amount and keeps the character's internal
    // detail; replacing the colour outright is what makes it read as one
    // solid silhouette. Last in the chain, so neither the sun nor a voxel
    // seam can mottle it.
    rgb = mix(rgb, ghostColor, ghost);
    return vec4(rgb, 1.0) * color;
  }
#endif
]]

-- Two compilations of SHADER: the plain scene, and the same thing with the
-- voxel wireframe compiled in. The wireframe needs shader derivatives
-- (fwidth), the one piece of this a driver can refuse, so it is a separate
-- build rather than a branch -- a refusal costs the grid and nothing else.
-- Each entry is nil = untried, false = unavailable.
local shaders = { [false] = nil, [true] = nil }
local activeShader = nil      -- the variant this pass bound

-- Scene canvases, one per NAMED SLOT. There are exactly two callers and
-- they want different sizes -- the free-roam pass renders at the window's
-- pixel dimensions, the overworld battle at the GB's 160x144 -- and a
-- single cached canvas made every battle entry and exit reallocate one.
-- A slot reallocates only when its OWN size changes, which is a window
-- resize, so the pair is stable for a session.
local slots = {}
local canvas, canvasW, canvasH = nil, 0, 0   -- the slot this pass bound
local held = nil                             -- and the whole record for it
local active = false

-- A READABLE depth canvas, so a later pass in the same frame can ask the
-- buffer questions rather than only write to it -- which is the whole of
-- what makes screen-space reflections possible (see Water).
--
-- `depth = true` in the target list, which is what this used to bind,
-- allocates an internal depth buffer that is written and tested and can
-- never be sampled. An explicit canvas is the same buffer with a texture
-- handle on it, and costs the same memory.
--
-- nil where the driver will not make one -- every depth format is optional
-- in GLES and a canvas is the only honest test of any of them, so this asks
-- for several in order of preference: 24 bits, the same 24 riding a stencil
-- (a pairing some mobile drivers will texture when the bare format they
-- refuse), 32-bit float, and 16 as the floor every GLES3 device can read.
-- Refused all four, beginScene falls straight back to the internal buffer,
-- which is exactly the old behaviour minus the reflections.
local DEPTH_FORMATS = { "depth24", "depth24stencil8", "depth32f", "depth16" }

local function newDepth(w, h)
  if not (love.graphics and love.graphics.newCanvas) then return nil end
  -- voxfix1: the self-test (Voxel3D.selfTest) can rule the readable depth
  -- canvas out for the session when the picture drawn with it comes back
  -- wrong; the internal buffer is then used, as on a driver with no format
  if Voxel3D.noReadableDepth then return nil end
  local c = nil
  local refused = {}
  for _, format in ipairs(DEPTH_FORMATS) do
    -- voxfix3: dpiscale 1, like every colour canvas it is paired with (the
    -- scene's PixelCanvas, the self-test's 8x8, planar/mirror below). LOVE
    -- defaults a canvas's dpiscale to the display's, so on a phone (density
    -- 2-3.5) this depth came out density x density times its colour -- and
    -- setCanvas refused the pair ("All canvases must have the same pixel
    -- dimensions"): the self-test then ruled readable depth out for the
    -- session and every lake lost its reflection, on a canvas sized w*d x h*d.
    local ok, made = pcall(love.graphics.newCanvas, w, h,
                           { format = format, readable = true, dpiscale = 1 })
    if ok and made then c = made Voxel3D.depthFormat = format break end
    refused[#refused + 1] = format .. " (" .. tostring(made) .. ")"   -- voxfix1
  end
  if not c then
    V.require("GpuReport").fail("readable depth canvas", table.concat(refused, "; ")
      .. " -- using the internal depth buffer, no water reflections")   -- voxfix1
    return nil
  end
  if #refused > 0 then V.require("GpuReport").note("depth format", Voxel3D.depthFormat .. " after refusing " .. table.concat(refused, "; ")) end  -- voxfix1
  -- nearest: a depth is a distance, and a blend of two of them is a
  -- distance to nothing. The march wants the texel it landed on.
  pcall(c.setFilter, c, "nearest", "nearest")
  pcall(c.setWrap, c, "clamp", "clamp")
  -- and no compare mode: with one set, Texel returns a 0/1 shadow verdict
  -- instead of the depth, which is not what any reader here wants
  pcall(c.setDepthSampleMode, c)
  return c
end

-- The bound target for the slot this pass holds: the colour canvas plus
-- either the readable depth canvas or the internal buffer.
local function depthTarget()
  if held and held.depth then
    return { held.canvas, depthstencil = held.depth }
  end
  return { canvas, depth = true }
end

-- Every GPU object one slot owns. The mirror is the copy of the frame the
-- water pass reads (see beginWater); it is only ever made if something asks
-- for one, so a session that never sees a lake never pays for it.
local function releaseSlot(slotHeld)
  for _, key in ipairs({ "canvas", "depth", "mirror",
                         "planar", "planarDepth" }) do
    local obj = slotHeld[key]
    if obj and obj.release then pcall(obj.release, obj) end
    slotHeld[key] = nil
  end
end

local IDENTITY = Mat4.identity()

-- Whether the driver admits to supporting derivatives. Only a hint --
-- the compile below is the real test -- but it saves building a shader
-- that was never going to work, and it is how LOVE reports the ES2
-- extension the grid rides on.
local function derivativesOK()
  if not (love.graphics and love.graphics.getSupported) then return false end
  local ok, caps = pcall(love.graphics.getSupported)
  return ok and caps and caps.shaderderivatives == true
end

-- The scene shader. `grid` asks for the wireframe variant, and nil comes
-- back when that one will not build -- callers then fall back to the plain
-- one rather than losing the whole 3D pass.
function Voxel3D.shader(grid,instanced)
  grid = grid and true or false
  local key=instanced and (grid and "stamp-grid" or "stamp") or grid
  if shaders[key] == nil then
    if grid and not derivativesOK() then
      shaders[key] = false
      V.require("GpuReport").fail("shader derivatives", "getSupported().shaderderivatives is false -- voxel grid lines off")  -- voxfix1
    else
      local ok, sh = pcall(love.graphics.newShader, Voxel3D.shaderSource(grid, instanced))  -- voxfix1
      shaders[key] = ok and sh or false
      -- voxfix1: the driver's own words, not a silent `false`
      if not ok then V.require("GpuReport").fail("scene shader compile (" .. tostring(key) .. ")", sh) end
    end
  end
  return shaders[key] or nil
end

-- voxfix1: the scene shader's full source for one variant. Separate so the
-- self-test can compile a PRIVATE copy (it must not touch the uniforms of the
-- live shader, whose values ShaderState caches) and so the no-shade fallback
-- below is one define rather than a second copy of the shader.
function Voxel3D.shaderSource(grid, instanced, noShade)
  local src = grid and ("#define VOXEL_GRID 1\n" .. SHADER) or SHADER
  if instanced then src = "#define STAMP_INSTANCES 1\n" .. src end
  if noShade or (noShade == nil and Voxel3D.noShadeAttribute) then
    src = "#define VOXFIX_NO_SHADE 1\n" .. src
  end
  return V.require("GraphicsCompat").shader(src)
end

-- Whether the 3D path can run at all. False on a headless test run (no
-- love.graphics), without shader support, or where a depth canvas cannot be
-- created -- every caller treats that as "stay on the 2D path".
function Voxel3D.available()
  if not (love.graphics and love.graphics.newCanvas
          and love.graphics.setDepthMode) then
    return false
  end
  if Voxel3D.shader() == nil then return false end
  -- voxfix1: a shader that COMPILES is not yet a picture that is RIGHT. The
  -- player report this answers -- the whole world very dark and colourless on
  -- one laptop, fine on another with the same ROM -- is a driver drawing the
  -- scene wrongly without any call failing. One tiny test draw through the
  -- real shader, read back, settles it before the player sees the world.
  return Voxel3D.selfTest()
end

-- ---------------------------------------------------------------- voxfix1 --
-- THE SELF-TEST. Draws one 8x8 quad through a private copy of the scene
-- shader -- a known two-texel texture, a known face shade, the same depth
-- target beginScene binds -- reads it back and compares. A wrong answer walks
-- a fallback ladder, each rung a thing a driver can get wrong:
--   1. the readable depth canvas  -> the internal depth buffer
--   2. the VertexShade attribute  -> flat faces (VOXFIX_NO_SHADE)
--   3. nothing left               -> voxel mode refused, with a note on
--                                    screen and the reason in log.txt
-- Runs once, the first time voxel mode is switched on (Pipelines only asks
-- `available` while the level is above 0). A driver that will not read a
-- canvas back cannot be judged; that is logged and the mode is allowed, as
-- it was before this existed.
Voxel3D.SELFTEST_TOLERANCE = 0.08
local selfTest = { done = false, ok = true, why = nil }

local function probePicture(readableDepth, noShade)
  local g = love.graphics
  local okS, sh = pcall(g.newShader, Voxel3D.shaderSource(false, false, noShade))
  if not okS then return nil, "compile: " .. tostring(sh) end
  local made = {}
  local function own(o) made[#made + 1] = o return o end
  local depthDone = false
  local result, why
  local okRun, err = pcall(function()
    local W = 8
    local color = own(g.newCanvas(W, W, { dpiscale = 1 }))
    local depth = nil
    if readableDepth then
      depth = newDepth(W, W)
      if not depth then error("no readable depth canvas") end
      own(depth)
    end
    local px = love.image.newImageData(2, 1)
    px:setPixel(0, 0, 0.8, 0.2, 0.2, 1)
    px:setPixel(1, 0, 0.2, 0.4, 0.9, 1)
    local tex = own(g.newImage(px))
    tex:setFilter("nearest", "nearest")
    local white = love.image.newImageData(1, 1)
    white:setPixel(0, 0, 1, 1, 1, 1)
    local blank = own(g.newImage(white))
    local clearMask = love.image.newImageData(1, 1)
    clearMask:setPixel(0, 0, 0, 0, 0, 0)
    local mask = own(g.newImage(clearMask))
    local s = 0.75
    local mesh = own(g.newMesh(Voxel3D.FORMAT, {
      { -1, -1, 0, 0, 0, s }, { 1, -1, 0, 1, 0, s }, { 1, 1, 0, 1, 1, s },
      { -1, -1, 0, 0, 0, s }, { 1, 1, 0, 1, 1, s }, { -1, 1, 0, 0, 1, s },
    }, "triangles", "static"))
    mesh:setTexture(tex)
    local I = Mat4.identity()
    local function send(name, ...) pcall(sh.send, sh, name, ...) end
    g.push("all")
    local okDraw, drawErr = pcall(function()
      g.setCanvas(depth and { color, depthstencil = depth } or { color, depth = true })
      g.clear(0, 0, 0, 0, true, true)
      g.setDepthMode("lequal", true)
      g.setMeshCullMode("none")
      g.setBlendMode("alpha", "alphamultiply")
      g.setColor(1, 1, 1, 1)
      g.origin()
      g.setShader(sh)
      send("vp", "row", I) send("model", "row", I) send("sunModel", "row", I) send("sunVP", "row", I)
      send("eye", { 0, 0, 0 }) send("pull", 0) send("curve", { 0, 0, 0 }) send("mirror", { 0, 0 })
      send("sunMap", blank) send("sunDark", 0) send("sunBias", 0) send("sunTexel", { 1, 1 })
      send("ghost", 0) send("ghostColor", { 0, 0, 0 }) send("dayTint", { 1, 1, 1 })
      send("glassMask", mask) send("glassSize", { 1, 1 }) send("glassNight", 0)
      send("glassPhase", 0) send("glassGlint", 0) send("glassOn", 0)
      g.draw(mesh)
    end)
    g.pop()
    depthDone = true
    if not okDraw then error("draw: " .. tostring(drawErr)) end
    local okRead, data = pcall(color.newImageData, color)
    if not okRead then result = "noreadback" why = tostring(data) return end
    local lr, lg, lb = data:getPixel(1, 4)
    local rr, rg, rb = data:getPixel(6, 4)
    pcall(data.release, data)
    local k = noShade and 1 or s
    local want = { 0.8 * k, 0.2 * k, 0.2 * k, 0.2 * k, 0.4 * k, 0.9 * k }
    local got = { lr, lg, lb, rr, rg, rb }
    local worst = 0
    for i = 1, 6 do worst = math.max(worst, math.abs(want[i] - got[i])) end
    why = ("left %.2f,%.2f,%.2f right %.2f,%.2f,%.2f want %.2f,%.2f,%.2f / %.2f,%.2f,%.2f")
      :format(lr, lg, lb, rr, rg, rb, want[1], want[2], want[3], want[4], want[5], want[6])
    result = worst <= Voxel3D.SELFTEST_TOLERANCE
  end)
  for _, o in ipairs(made) do if o.release then pcall(o.release, o) end end
  pcall(sh.release, sh)
  if not okRun then return nil, tostring(err) end
  return result, why
end
Voxel3D._probePicture = probePicture   -- named for the harness

function Voxel3D.selfTest()
  if selfTest.done then return selfTest.ok end
  selfTest.done = true
  local Report = V.require("GpuReport")
  Report.describe()
  if os.getenv and os.getenv("POKEPORT_VOXEL_SELFTEST") == "off" then
    Report.note("self-test", "skipped (POKEPORT_VOXEL_SELFTEST=off)")
    return true
  end
  local readable = (not Voxel3D.noReadableDepth) and newDepth(2, 2) or nil
  if readable then pcall(readable.release, readable) end
  local steps = {}
  local function try(label, rd, ns)
    local r, why = probePicture(rd, ns)
    steps[#steps + 1] = label .. ": " .. (r == true and "ok" or r == "noreadback" and "no readback"
      or (r == false and "WRONG PICTURE" or "error")) .. " (" .. tostring(why) .. ")"
    return r
  end
  local r = try(readable and "readable depth" or "internal depth", readable ~= nil, false)
  if r == true or r == "noreadback" then
    Report.note("self-test", table.concat(steps, "; "))
    return true
  end
  if readable then
    r = try("internal depth", false, false)
    if r == true then
      Voxel3D.noReadableDepth = true
      Voxel3D.invalidate()
      Report.fail("self-test", table.concat(steps, "; ") .. " -- using the internal depth buffer")
      return true
    end
  end
  local flatDepth = readable ~= nil
  r = try("flat faces", flatDepth, true)
  if r ~= true and flatDepth then
    flatDepth = false
    r = try("flat faces, internal depth", false, true)
  end
  if r == true then
    if readable and not flatDepth then Voxel3D.noReadableDepth = true end
    Voxel3D.noShadeAttribute = true
    for k in pairs(shaders) do
      if shaders[k] and shaders[k].release then pcall(shaders[k].release, shaders[k]) end
      shaders[k] = nil
    end
    Voxel3D.invalidate()
    Report.fail("self-test", table.concat(steps, "; ") .. " -- face shading off (VertexShade)")
    return true
  end
  selfTest.ok = false
  selfTest.why = table.concat(steps, "; ")
  Report.fail("self-test", selfTest.why .. " -- VOXEL MODE REFUSED on this GPU")
  local okP, Pipelines = pcall(require, "src.render.Pipelines")
  if okP and Pipelines.notice then
    pcall(Pipelines.notice, "VOXEL MODE IS NOT SUPPORTED ON THIS GPU - see log.txt", 6)
  end
  return false
end

function Voxel3D.selfTestResult() return selfTest.done, selfTest.ok, selfTest.why end

-- Build a mesh in the shared format. `verts` is the LOVE vertex list and
-- `map` the triangle index list. Returns nil when meshes are unavailable,
-- which the callers treat the same way they treat a missing model.
function Voxel3D.newMesh(verts, map)
  if #verts == 0 then return nil end
  local ok, mesh = pcall(love.graphics.newMesh, Voxel3D.FORMAT, verts,
                         "triangles", "static")
  if not ok then return nil end
  if map and #map > 0 then pcall(mesh.setVertexMap, mesh, map) end
  return mesh
end

-- The quad corner offsets and UV corners for one face direction, in the
-- order the vertex map below stitches into two triangles. Corners are unit
-- offsets from the voxel's (x, y, z) minimum corner.
Voxel3D.FACE_CORNERS = {
  [1] = { { 1, 0, 0 }, { 1, 0, 1 }, { 1, 1, 1 }, { 1, 1, 0 } },  -- +X
  [2] = { { 0, 0, 1 }, { 0, 0, 0 }, { 0, 1, 0 }, { 0, 1, 1 } },  -- -X
  [3] = { { 0, 1, 0 }, { 1, 1, 0 }, { 1, 1, 1 }, { 0, 1, 1 } },  -- +Y
  [4] = { { 0, 0, 1 }, { 1, 0, 1 }, { 1, 0, 0 }, { 0, 0, 0 } },  -- -Y
  [5] = { { 0, 0, 1 }, { 1, 0, 1 }, { 1, 1, 1 }, { 0, 1, 1 } },  -- +Z
  [6] = { { 1, 0, 0 }, { 0, 0, 0 }, { 0, 1, 0 }, { 1, 1, 0 } },  -- -Z
}

-- Append the six indices of quad `n` (0-based) to a triangle index list.
function Voxel3D.pushQuad(map, n)
  local b = n * 4
  map[#map + 1] = b + 1
  map[#map + 1] = b + 2
  map[#map + 1] = b + 3
  map[#map + 1] = b + 1
  map[#map + 1] = b + 3
  map[#map + 1] = b + 4
end

-- ---------------------------------------------------------------- camera --

-- An explicit camera, replacing the orbit below for as long as it is set:
-- { eye = {x,y,z}, focus = {x,y,z}, fov = radians, curve = k or nil,
--   up = {x,y,z} or nil }.
--
-- A caller with matrices of its own -- the VR eyes, whose view comes from
-- a tracked pose and whose projection is an off-centre frustum no
-- eye/focus/fov triple can express -- sets `view` and `proj` instead, and
-- the eye/focus fields stay for everything that reasons about the camera
-- rather than projecting with it (setLook, the sky, the water's lean).
--
-- The orbit is the free-roam camera and it is described entirely by ONE
-- number, the pitch, because that is all a camera following the player over
-- their own map ever needs. A staged shot -- the overworld battle's
-- over-the-shoulder rig (see BattleCam) -- is a placed camera: it has a yaw,
-- it does not sit above its focus, and its framing comes from the arena
-- rather than from the view size. Rather than widen the orbit into
-- something that could express both and be the wrong shape for each, a
-- caller with a camera of its own simply hands it over.
--
-- Everything downstream is unchanged by this: the shader uniforms, project()
-- and the overlay all read Voxel3D.vp / Voxel3D.eye, which are set the same
-- way either way.
Voxel3D.camera = nil

-- THE FLOOR THE VIEW IS CENTRED ON.
--
-- The orbit used to look at Y = 0 -- the world datum -- whatever the player
-- was standing on.  Walk up a flight of Sootopolis' steps and the terrace
-- rose under you while the camera stayed pointed at the water level, so the
-- player slid up the screen and the frame filled with the ground behind
-- them.  In the flat view the camera follows the player exactly; in 3D it
-- has to follow them in Y as well, or a town with any verticality in it
-- walks its own subject out of frame.
--
-- VoxelScene sets this each frame from the height of the CELL the player is
-- standing on, not from the sprite: a ledge hop arcs the sprite and the
-- camera must not arc with it.  Zero everywhere the world is flat, which is
-- most of Kanto and Johto, so nothing there moves.
Voxel3D.groundY = 0

-- This frame's camera RAY FAN, set by viewProjection alongside vp: the
-- world direction a canvas point looks along (see Sky.paint's `ray`).
-- Present for every free-pitch camera -- the VR eyes bring theirs
-- (VRRig.eyeCamera), a placed eye/focus camera gets one built -- and nil
-- for the orbit, whose frame-hung sky is the classic look.
Voxel3D.skyRayLive = nil

-- ------- which way, and how steeply, this camera looks
--
-- Two facts about the view direction, set alongside the eye and the focus
-- because they ARE the eye and the focus, and read by anything that has to
-- reason about the camera's ATTITUDE rather than about a point in front of
-- it:
--
--   lookFlat   the view direction flattened onto the ground plane and
--              normalized -- "the way the horizon lies from here", which is
--              what a reflection leans toward at the steeper rungs (Water).
--   descent    how far below horizontal the view runs, as a sine: 0 looking
--              level, 1 looking straight down. It is the number that says
--              whether there is a horizon in frame at all, and it answers
--              the same way for the orbit and for a placed battle camera --
--              which is why this is derived from the two vectors rather than
--              read off Voxel.angle, a rung the battle camera does not have.
--
-- A camera looking exactly straight down has no horizontal direction at all,
-- and lookFlat then keeps whatever it last held rather than becoming a zero
-- vector nothing downstream could normalize.
Voxel3D.lookFlat = { 0, 0, -1 }
Voxel3D.descent = 0

local function setLook(eye, focus)
  local dx = focus[1] - eye[1]
  local dy = focus[2] - eye[2]
  local dz = focus[3] - eye[3]
  local len = math.sqrt(dx * dx + dy * dy + dz * dz)
  if len < 1e-6 then return end
  Voxel3D.descent = math.max(0, math.min(1, -dy / len))
  local flat = math.sqrt(dx * dx + dz * dz)
  if flat < 1e-6 then return end
  Voxel3D.lookFlat = { dx / flat, 0, dz / flat }
end

-- View and projection for a `vw` x `vh` world-pixel view centred on
-- (cx, cy) in world pixels. Returns the combined matrix.
function Voxel3D.viewProjection(cx, cy, vw, vh)
  local cam = Voxel3D.camera
  if cam then
    local eye, focus = cam.eye, cam.focus
    Voxel3D.eye = eye
    -- kept beside the eye for horizonY: where the sky's pale end goes is a
    -- question about which way this camera looks, and only these two answer it
    Voxel3D.focus = focus
    setLook(eye, focus)
    -- a camera that brought its own matrices (a VR eye) projects with
    -- them; only the clip-space Y flip is added, for the same canvas
    -- reason as every other branch here
    if cam.view and cam.proj then
      Voxel3D.fovY = cam.fov
      -- the VR eyes bring their fan with them (VRRig.eyeCamera)
      Voxel3D.skyRayLive = cam.skyRay
      return Mat4.mul(Mat4.mul(Mat4.scale(1, -1, 1), cam.proj), cam.view)
    end
    local dx = eye[1] - focus[1]
    local dy = eye[2] - focus[2]
    local dz = eye[3] - focus[3]
    local dist = math.max(1, math.sqrt(dx * dx + dy * dy + dz * dz))
    -- kept for the passes that measure an ANGLE against this camera rather
    -- than a position: the water's reflected sun is sized in radians, and
    -- radians per canvas pixel is exactly this over the frame height
    Voxel3D.fovY = cam.fov
    local proj = Mat4.perspective(cam.fov, vw / vh,
                                  math.max(1, dist * 0.05), dist * 4 + 4096)
    -- the same clip-space Y flip the orbit needs, for the same reason: we
    -- bypass LOVE's transform_projection and canvas coordinates run Y down
    proj = Mat4.mul(Mat4.scale(1, -1, 1), proj)
    -- The camera's RAY FAN, for the sky's skybox path (Sky.paint's `ray`):
    -- a placed camera with a FREE PITCH -- the first-person rig, steered
    -- by a mouse on the flat screen -- must not hang its gradient off the
    -- frame, or looking up and down drags the bands with the view. Built
    -- from the very basis the view below is: forward, the true right, the
    -- true up, and the symmetric frustum's tangents.
    local upv = cam.up or { 0, 1, 0 }
    local fx, fy, fz = -dx / dist, -dy / dist, -dz / dist
    local crx = fy * upv[3] - fz * upv[2]
    local cry = fz * upv[1] - fx * upv[3]
    local crz = fx * upv[2] - fy * upv[1]
    local crl = math.sqrt(crx * crx + cry * cry + crz * crz)
    if crl > 1e-6 then
      crx, cry, crz = crx / crl, cry / crl, crz / crl
      local cux = cry * fz - crz * fy
      local cuy = crz * fx - crx * fz
      local cuz = crx * fy - cry * fx
      local tanY = math.tan(cam.fov / 2)
      local tanX = tanY * (vw / vh)
      Voxel3D.skyRayLive = {
        base = { fx - crx * tanX + cux * tanY,
                 fy - cry * tanX + cuy * tanY,
                 fz - crz * tanX + cuz * tanY },
        du = { crx * 2 * tanX, cry * 2 * tanX, crz * 2 * tanX },
        dv = { cux * -2 * tanY, cuy * -2 * tanY, cuz * -2 * tanY },
      }
    else
      Voxel3D.skyRayLive = nil
    end
    -- world up by default, so the horizon stays level -- a placed camera
    -- that rolled with its own pitch would tip the whole arena. A caller
    -- may hand its own up: the first-person BLEND does, because its far
    -- end is the orbit, whose up leans with the pitch -- world up at the
    -- orbit's steep end degenerates against a straight-down view.
    return Mat4.mul(proj, Mat4.lookAt(eye, focus, cam.up or { 0, 1, 0 }))
  end

  -- the orbit: a fixed pitch per rung, and the classic frame-hung sky --
  -- no ray fan wanted
  Voxel3D.skyRayLive = nil

  local a = Voxel.angle
  local focal = Voxel.FOCAL
  local dist = focal * vh
  -- the FOV that makes a straight-down camera at `dist` frame exactly `vh`
  -- world pixels, which is the framing the flat view already has
  local fov = 2 * math.atan(1 / (2 * focal))
  Voxel3D.fovY = fov

  -- ...lifted onto the floor the player is standing on, eye and focus
  -- together, so the framing is identical and only its datum moves.
  local gy = Voxel3D.groundY or 0
  local focus = { cx, gy, cy }
  local eye = { cx, gy + dist * math.cos(a), cy + dist * math.sin(a) }
  -- exposed for camera-facing billboards (VoxelScene yaws sprites at it)
  Voxel3D.eye = eye
  Voxel3D.focus = focus
  setLook(eye, focus)
  -- perpendicular to the view direction in the YZ plane: north is screen-up
  -- when looking straight down, +Y is screen-up when looking level. Never
  -- parallel to the view direction, so there is no degenerate a = 0 case.
  local up = { 0, math.sin(a), -math.cos(a) }

  local proj = Mat4.perspective(fov, vw / vh,
                                math.max(1, dist * 0.05), dist * 4 + 4096)
  -- Flip clip-space Y. Mat4.perspective emits textbook GL clip space with
  -- +Y up, but we bypass LOVE's own transform_projection, and LOVE's canvas
  -- coordinates run Y DOWN -- so without this the entire scene composites
  -- vertically mirrored: north at the bottom and buildings extruding
  -- downward. Winding flips with it, which is free here because the pass
  -- draws with culling off.
  proj = Mat4.mul(Mat4.scale(1, -1, 1), proj)
  return Mat4.mul(proj, Mat4.lookAt(eye, focus, up))
end

-- ------- the horizon
--
-- Where the ground plane's vanishing line lands, in canvas pixels down from the
-- top edge, or nil when this camera has no horizon to find.
--
-- Not a fraction picked by eye. A direction ALONG the ground is a point at
-- infinity, and putting one through the same matrix the geometry is drawn with
-- gives the line every ground plane in the scene converges on -- so the sky's
-- pale end meets the horizon at any pitch, fov, window shape or zoom, and rides
-- the camera tween instead of having to be retuned against it.
--
-- The world CURVE is not in it, and cannot be: it bends distant ground down in
-- the vertex shader, so the ground's apparent edge sits BELOW this line by
-- however much the bend took. What shows in between is the haze the sky's fill
-- already is, which is what a curved-away horizon should look like.
--
-- nil in two cases, both meaning "no horizon in this frame": a camera looking
-- straight down, whose forward direction has no horizontal part to send to
-- infinity, and one whose vanishing line is behind it.
function Voxel3D.horizonY(h)
  local m, eye, focus = Voxel3D.vp, Voxel3D.eye, Voxel3D.focus
  if not (m and eye and focus and h and h > 0) then return nil end
  local dx = focus[1] - eye[1]
  local dz = focus[3] - eye[3]
  local len = math.sqrt(dx * dx + dz * dz)
  if len < 1e-6 then return nil end
  dx, dz = dx / len, dz / len
  -- a DIRECTION, so its w is zero and the matrix's translation column drops
  -- out; the clip-space Y flip is already baked into m, so this comes out in
  -- canvas coordinates rather than needing one
  local y = m[5] * dx + m[7] * dz
  local w = m[13] * dx + m[15] * dz
  if w <= 1e-6 then return nil end
  return (y / w * 0.5 + 0.5) * h
end

-- The horizon as a LINE rather than a row, for a camera that can ROLL --
-- a VR eye. A head tipped sideways tips the true horizon across the
-- canvas, and a sky painted in flat rows then visibly hinges with the
-- head. So: project the flat forward direction (a point ON the vanishing
-- line) and the same direction nudged a hair of world-up (a point just
-- above it); the difference is the canvas direction "down toward the
-- ground", perpendicular to the horizon however the head is tipped.
--
-- Returns (ax, ay, edge, top): a unit axis in canvas pixels pointing from
-- sky toward ground, the horizon's signed distance along it -- a pixel at
-- canvas (x, y) is above the horizon while x*ax + y*ay < edge -- and,
-- when `elev` (radians) is given, the distance the direction that far
-- ABOVE the horizon projects to. `top` is what pins the gradient's far
-- end to a real direction in the sky: extrapolating it linearly from a
-- pixels-per-radian estimate left the bands sliding as a pitch moved the
-- horizon through the frame, because a perspective's rows are tan-spaced,
-- not angle-spaced. nil `top` (the elevated direction is outside this
-- frustum's forward hemisphere) leaves the caller its estimate. nil
-- everything with no horizon in front of this camera.
function Voxel3D.horizonLine(w, h, elev)
  local m, eye, focus = Voxel3D.vp, Voxel3D.eye, Voxel3D.focus
  if not (m and eye and focus and w and h and h > 0) then return nil end
  local dx = focus[1] - eye[1]
  local dz = focus[3] - eye[3]
  local len = math.sqrt(dx * dx + dz * dz)
  if len < 1e-6 then return nil end
  dx, dz = dx / len, dz / len
  local function proj(vx, vy, vz)
    local x = m[1] * vx + m[2] * vy + m[3] * vz
    local y = m[5] * vx + m[6] * vy + m[7] * vz
    local ww = m[13] * vx + m[14] * vy + m[15] * vz
    if ww <= 1e-6 then return nil end
    return (x / ww * 0.5 + 0.5) * w, (y / ww * 0.5 + 0.5) * h
  end
  local qx, qy = proj(dx, 0, dz)
  if not qx then return nil end
  local rx, ry = proj(dx, 0.02, dz)
  if not rx then return nil end
  local ax, ay = qx - rx, qy - ry
  local al = math.sqrt(ax * ax + ay * ay)
  if al < 1e-6 then ax, ay = 0, 1 else ax, ay = ax / al, ay / al end
  local top = nil
  if elev then
    local ce, se = math.cos(elev), math.sin(elev)
    local tx, ty = proj(dx * ce, se, dz * ce)
    if tx then top = tx * ax + ty * ay end
  end
  return ax, ay, qx * ax + qy * ay, top
end

-- ------- the hour's light
--
-- What the scene shader multiplies every surface by (see dayTint in the
-- shader). Set per pass by whoever knows what map is being drawn --
-- VoxelScene for free-roam, BattleScene for the arena -- because "is this
-- outdoors" is the map's question, not this pass's. Neutral until somebody
-- answers it, so a caller that never does draws exactly what it always drew.
Voxel3D.tint = { 1, 1, 1 }

-- The window-glass pass, set the same way and for the same reason: the
-- MASK belongs to the map's tileset (GlassMask.texture) and how lit the
-- panes are belongs to the hour and to being outdoors at all
-- (DayNight.windowLight). nil / 0 -- the defaults -- draw no glass effect.
Voxel3D.glassMask = nil
Voxel3D.glassNight = 0

-- the glint, fed by the camera's TRAVEL rather than by a clock (see
-- VoxelScene.glintStep): the phase is radians already wrapped to 2pi, and
-- the strength is 0 whenever the view has been still for a beat
Voxel3D.glassPhase = 0
Voxel3D.glassGlint = 0

-- The sun or moon disc's place on this camera's canvas, or nil when the
-- body is set, on the southern half of the sky, or behind the camera.
--
-- The direction comes from DayNight (true bearing, squashed elevation) and
-- goes through the SAME matrix the geometry is drawn with, as a point at
-- infinity -- exactly how horizonY finds the vanishing line. So the disc's
-- azimuth is honest: it stands over the point on the horizon its shadows
-- point away from, at every pitch, fov, window shape and zoom.
--
-- Must run after beginScene has set Voxel3D.vp for this frame's camera.
function Voxel3D.skyBody(w, h)
  local m = Voxel3D.vp
  local b = m and DayNight.body()
  if not b then return nil end
  local x = m[1] * b.dx + m[2] * b.dy + m[3] * b.dz
  local y = m[5] * b.dx + m[6] * b.dy + m[7] * b.dz
  local ww = m[13] * b.dx + m[14] * b.dy + m[15] * b.dz
  if ww <= 1e-6 then return nil end
  local amt, color = DayNight.glow()
  return {
    x = (x / ww * 0.5 + 0.5) * w,
    y = (y / ww * 0.5 + 0.5) * h,
    -- the body's WORLD direction, for the skybox path: a ray-fan caller
    -- measures the twilight glow by the angle between a pixel's ray and
    -- this, so the glow is pinned to the sky like the bands are (see
    -- Sky.paint's glowDir)
    dx = b.dx, dy = b.dy, dz = b.dz,
    moon = b.moon,
    glowAmt = amt,
    glowColor = color,
  }
end

-- ------- the VR sky's world-anchored pieces
--
-- Both exist because a headset showed the shortcuts: a gradient painted
-- off the frame moved with the head that carried the frame, and a
-- screen-space disc re-snapped its cell grid with every head movement
-- and held its face square to the canvas instead of to the world. The
-- gradient's fix rides the camera record itself (skyRay -- see VRRig and
-- Sky's useRay path); the disc's is below.

-- The sun or moon as a QUAD IN THE WORLD: the baked cell art
-- (Sky.discImage) on a square spanned about the hour's direction, its
-- corners projected through this very eye -- so the disc is pinned to
-- the sky like the terrain is to the ground, stable under every head
-- motion, its face upright over the world. Runs inside beginScene's sky
-- window, before the depth mode is set, so the world draws over it.
local discMesh = nil

local function drawWorldDisc(w, h)
  local b = DayNight.body()
  if not (b and b.dy and b.dy > 0.005) then return end
  local amt = DayNight.glow()
  local img = Sky.discImage(b.moon, Sky.discLooming(amt, b.moon))
  if not img then return end
  local m = Voxel3D.vp
  if not m then return end
  local hl = math.sqrt(b.dx * b.dx + b.dz * b.dz)
  if hl < 1e-6 then return end
  -- right = horizontal, perpendicular to the direction; up completes it
  local rx, rz = b.dz / hl, -b.dx / hl
  local ux = -rz * b.dy
  local uy = rz * b.dx - rx * b.dz
  local uz = rx * b.dy
  local ul = math.sqrt(ux * ux + uy * uy + uz * uz)
  if ul < 1e-6 then return end
  ux, uy, uz = ux / ul, uy / ul, uz / ul
  if uy < 0 then ux, uy, uz = -ux, -uy, -uz end
  -- apparent size is an ANGLE, the same fraction of the view the flat
  -- screen's disc takes of its frame; the low sun looms exactly as there
  local ang = Sky.DISC_FRAC * (Voxel3D.fovY or 1)
  if Sky.discLooming(amt, b.moon) then ang = ang * 1.4 end
  local k = math.tan(ang)
  local verts = {}
  local corners = { { -1, -1, 0, 1 }, { 1, -1, 1, 1 },
                    { 1, 1, 1, 0 }, { -1, 1, 0, 0 } }
  for i, c in ipairs(corners) do
    local vx = b.dx + (rx * c[1] + ux * c[2]) * k
    local vy = b.dy + (uy * c[2]) * k
    local vz = b.dz + (rz * c[1] + uz * c[2]) * k
    local x = m[1] * vx + m[2] * vy + m[3] * vz
    local y = m[5] * vx + m[6] * vy + m[7] * vz
    local ww = m[13] * vx + m[14] * vy + m[15] * vz
    if ww <= 1e-6 then return end
    verts[i] = { (x / ww * 0.5 + 0.5) * w, (y / ww * 0.5 + 0.5) * h,
                 c[3], c[4] }
  end
  pcall(function()
    if not discMesh then
      discMesh = love.graphics.newMesh(4, "fan", "stream")
    end
    discMesh:setVertices(verts)
    discMesh:setTexture(img)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(discMesh)
  end)
end

-- ---------------------------------------------------------------- voxfix3 --
-- THE SCENE'S SIZE, FITTED TO WHAT THE GPU WILL MAKE. The world and battle
-- passes render at the window's framebuffer PIXEL size (main.lua sceneSize,
-- BattleScene.pixelSize), into dpiscale-1 canvases. A GPU caps a texture's
-- side (getSystemLimits().texturesize: 4096 on many phones, 2048 is GLES3's
-- floor) and may refuse less than that when memory is short. fitSize keeps
-- the aspect and returns the size to render at plus the factor applied
-- (1 = untouched); the engine stretches whatever comes back to the window.
-- sideCap is lowered by canvasRefused, so a refusal is retried at half size
-- on the next frame rather than failing the same way forever.
Voxel3D.sideCap = nil           -- session cap on either side, nil = none
Voxel3D.SIDE_FLOOR = 256        -- below this a scene is not worth drawing

function Voxel3D.textureLimit()
  local g = love.graphics
  if not (g and g.getSystemLimits) then return nil end
  local ok, lim = pcall(g.getSystemLimits)
  local n = ok and lim and tonumber(lim.texturesize) or nil
  return (n and n > 0) and n or nil
end

function Voxel3D.fitSize(w, h)
  local max = Voxel3D.textureLimit()
  if Voxel3D.sideCap then max = math.min(max or Voxel3D.sideCap, Voxel3D.sideCap) end
  if not (max and (w > max or h > max)) then return w, h, 1 end
  local k = max / math.max(w, h)
  return math.max(1, math.floor(w * k)), math.max(1, math.floor(h * k)), k
end

function Voxel3D.canvasRefused(w, h, err)
  local Report = V.require("GpuReport")
  local side = math.floor(math.max(w, h) / 2)
  if side >= Voxel3D.SIDE_FLOOR then
    Voxel3D.sideCap = math.min(Voxel3D.sideCap or side, side)
    Report.fail("scene canvas " .. w .. "x" .. h, tostring(err) .. " -- retrying at half size (side cap "
      .. Voxel3D.sideCap .. ")")
    return
  end
  if not Voxel3D.sizeRefusedNoted then   -- once: this is reached every frame from here on
    Voxel3D.sizeRefusedNoted = true
    Report.fail("scene canvas " .. w .. "x" .. h, tostring(err) .. " -- no smaller size left, 2D path kept")
    local okP, Pipelines = pcall(require, "src.render.Pipelines")
    if okP and Pipelines.notice then
      pcall(Pipelines.notice, "VOXEL MODE: THIS GPU REFUSED THE 3D CANVAS - see log.txt", 6)
    end
  end
end

-- ----------------------------------------------------------------- scene --

-- Begin the 3D pass into a `w` x `h` pixel canvas centred on world
-- (cx, cy), covering `vw` x `vh` world pixels. Returns false when the pass
-- could not start, in which case the caller must not call endScene.
-- `sky` is an optional {r, g, b, a} in 0..1 to clear the void to, for the
-- pitch where the horizon is in frame (VoxelScene.skyFor). nil leaves the
-- void transparent, which is what every rung below it wants.
-- `slot` names which cached canvas to render into (see `slots` above);
-- omitted is the free-roam world pass.
function Voxel3D.beginScene(w, h, cx, cy, vw, vh, sky, slot)
  -- the wireframe variant when the player has it on AND it built; either
  -- answer falls through to the plain scene rather than to no scene
  local grid = VoxelGrid.enabled()
  local sh = grid and Voxel3D.shader(true) or nil
  if not sh then
    grid, sh = false, Voxel3D.shader()
  end
  if not sh then return false end
  local name = slot or "world"
  local slotHeld = slots[name]
  if not (slotHeld and slotHeld.w == w and slotHeld.h == h) then
    local ok, c = PixelCanvas.new(w, h)
    if not ok then
      -- voxfix3: a refused scene canvas used to drop the mode to 2D every
      -- frame with nothing said. Halve the session's side cap (the callers
      -- size through Voxel3D.fitSize, so the NEXT frame asks for half) and
      -- say why in log.txt; below the floor, refuse with a note on screen.
      Voxel3D.canvasRefused(w, h, c)
      return false
    end
    c:setFilter("nearest", "nearest")
    if slotHeld then releaseSlot(slotHeld) end
    -- the depth canvas is sized with its colour, so a window resize
    -- reallocates the pair together and they can never disagree
    slotHeld = { canvas = c, w = w, h = h, depth = newDepth(w, h) }
    slots[name] = slotHeld
  end
  held = slotHeld
  canvas, canvasW, canvasH = held.canvas, w, h
  -- a depth buffer is what makes occlusion real: walk behind a building and
  -- the building wins, with no y-sorting anywhere
  local ok = pcall(love.graphics.setCanvas, depthTarget())
  if not ok and held.depth then
    -- the readable canvas would not bind; fall back to the internal buffer
    -- for the rest of this session rather than losing the whole 3D pass
    pcall(held.depth.release, held.depth)
    held.depth = nil
    ok = pcall(love.graphics.setCanvas, depthTarget())
  end
  if not ok then
    pcall(love.graphics.setCanvas)
    return false
  end
  -- Ahead of the clear, because the sky's bands are placed off the ground
  -- plane's vanishing line and that is a property of this matrix.
  Voxel3D.vp = Voxel3D.viewProjection(cx, cy, vw, vh)
  -- This frame's pixels per WORLD pixel: the size a diorama pixel is on
  -- screen. The sky's dither grid is cut to it, and so is the water's --
  -- one number, so the two break up on the same checkerboard.
  Voxel3D.cell = w / math.max(1, vw or w)
  -- A FREE-PITCH camera's sky is ANCHORED IN SPACE, where the orbit's is
  -- glued to the frame. One discriminator: skyRayLive, set by
  -- viewProjection above for every camera whose pitch the player steers
  -- -- the VR eyes and the flat first-person rig alike. With a fan, the
  -- gradient is a SKYBOX (every pixel takes its band, and its GBC
  -- checker, from its ray's true elevation -- no motion of the camera
  -- moves a band, only the clock recolours them) and the sun or moon
  -- hangs in the WORLD (drawWorldDisc). Without one -- the orbit, whose
  -- pitch is the rung's -- the classic frame-hung painting stands.
  local skyRay = Voxel3D.skyRayLive
  local hy = Voxel3D.horizonY(h)
  -- where the sky's bottom edge lands, which is what the reflection
  -- reads its bands against (see Water). nil when nothing painted bands.
  Voxel3D.skyEdge = (sky and sky.bands) and Sky.region(h, hy) or nil
  if sky then
    love.graphics.clear(sky[1], sky[2], sky[3], sky[4] or 1, true, true)
    -- The sky goes down here, in the one window in this function where a
    -- rectangle is just a rectangle: the depth mode and the scene shader are
    -- both set below. Sky.paint puts them aside anyway -- beginScene is not the
    -- only thing that has ever left a shader bound.
    --
    -- w / vw is this frame's pixels per WORLD pixel, which is the size a diorama
    -- pixel is on screen: the sky's dither grid is cut to that, so its squares
    -- are the same size as the world's own and follow every resize and zoom.
    -- The banded sky also hangs the hour's sun or moon (skyBody projects it
    -- through this very camera); a flat sky has no bands and hangs nothing.
    if skyRay and sky.bands then
      Sky.paint(w, h, sky, nil, Voxel3D.cell, Voxel3D.skyBody(w, h),
                nil, nil, skyRay)
      drawWorldDisc(w, h)
    else
      Sky.paint(w, h, sky, hy, Voxel3D.cell,
                sky.bands and Voxel3D.skyBody(w, h) or nil)
    end
  else
    love.graphics.clear(0, 0, 0, 0, true, true)
  end
  love.graphics.setDepthMode("lequal", true)
  -- models mirror on X for right-facing and alternate walk steps, which
  -- flips winding; hidden faces are already culled at build time, so there
  -- is nothing to gain from backface culling and a real bug to avoid
  love.graphics.setMeshCullMode("none")
  love.graphics.setShader(sh)
  love.graphics.setColor(1, 1, 1, 1)
  ShaderState.send(sh, "vp", "row", Voxel3D.vp)
  ShaderState.send(sh, "eye", Voxel3D.eye)
  -- the sun's frame, filled by ShadowMap just before this pass opened.
  -- Sent unconditionally: the sampler is declared either way, and leaving
  -- one unbound is a driver-dependent crash rather than a fallback.
  local map = ShadowMap.active()
  ShaderState.send(sh, "sunVP", "row", map and ShadowMap.uvVP or IDENTITY)
  local tex = ShadowMap.texture()
  if tex then ShaderState.send(sh, "sunMap", tex) end
  ShaderState.send(sh, "sunDark", map and Voxel3D.SHADOW_ALPHA or 0)
  ShaderState.send(sh, "sunBias", ShadowMap.bias)
  local texel = 1 / ShadowMap.res
  ShaderState.send(sh, "sunTexel", { texel, texel })
  if grid then
    ShaderState.send(sh, "gridDark", VoxelGrid.DARK)
    ShaderState.send(sh, "gridWidth", VoxelGrid.width())
  end
  -- ordinary shading until the silhouette pass asks for otherwise. Sent
  -- every frame rather than once, because a scene that opened mid-ghost --
  -- a driver hiccup between beginGhost and endGhost -- would otherwise
  -- start out flattening everything it drew.
  ShaderState.send(sh, "ghost", 0)
  ShaderState.send(sh, "ghostColor", Voxel3D.GHOST_COLOR)
  -- and the world the right way up, reset per frame for the same reason
  -- `ghost` is: a frame that opened in the middle of a planar pass -- a
  -- driver hiccup between beginPlanar and endPlanar -- would otherwise draw
  -- the entire scene reflected in a plane nobody asked about.
  ShaderState.send(sh, "mirror", { 0, 0 })
  -- the hour's light, as the caller last set it (see Voxel3D.tint)
  ShaderState.send(sh, "dayTint", Voxel3D.tint or { 1, 1, 1 })
  -- the window glass: the tileset's mask (or the blank -- the sampler is
  -- declared either way, and unbound is a driver-dependent crash), how lit
  -- the panes are, and the movement-fed glint as the caller last set it
  local mask = Voxel3D.glassMask or GlassMask.blank()
  if mask then
    ShaderState.send(sh, "glassMask", mask)
    local ok, mw, mh = pcall(mask.getDimensions, mask)
    ShaderState.send(sh, "glassSize", { ok and mw or 1, ok and mh or 1 })
  end
  ShaderState.send(sh, "glassNight", Voxel3D.glassNight or 0)
  ShaderState.send(sh, "glassPhase", Voxel3D.glassPhase or 0)
  ShaderState.send(sh, "glassGlint", Voxel3D.glassGlint or 0)
  -- on until a sprite pass says otherwise, reset per frame like `ghost`
  ShaderState.send(sh, "glassOn", 1)
  -- the curved world bends about the camera's focus, so the horizon keeps
  -- a fixed distance ahead of the player rather than sitting on the map.
  -- A placed camera may decline it outright (Voxel3D.camera.curve = 0).
  local placed = Voxel3D.camera
  Voxel3D.curveK = (placed and placed.curve) or WorldCurve.k(vh)
  Voxel3D.curveX, Voxel3D.curveZ = cx, cy
  ShaderState.send(sh, "curve", { cx, cy, Voxel3D.curveK })
  -- clip w at the focus point, the reference depth project() reports scale
  -- against (so scale == 1 for anything standing at the view centre)
  local m = Voxel3D.vp
  Voxel3D.focusW = m[13] * cx + m[14] * 0 + m[15] * cy + m[16]
  activeShader = sh
  active = true
  return true
end

-- Depth handling for the character pass. Gen 1 draws sprites over the
-- background unconditionally, so characters render with the depth test
-- forced to pass (still writing depth: the grass mesh drawn after them
-- tests against it to overdraw feet). "test" restores normal occlusion.
function Voxel3D.depth(mode)
  if not active then return end
  pcall(love.graphics.setDepthMode, mode == "always" and "always" or "lequal",
        true)
end

-- ------------------------------------------------ the player's own ghost --

-- The silhouette's colour, and how solid it is.
--
-- ONE flat grey rather than a dimmed copy of the sprite, so the shape reads
-- at a glance instead of competing with whatever is showing through it --
-- and translucent rather than opaque, so it stays a hint of where the
-- player is rather than a hole punched in the building. The wall it is
-- seen through still shows, which is what keeps it reading as "behind
-- that" instead of "in front of it".
Voxel3D.GHOST_COLOR = { 0.26, 0.26, 0.28 }
Voxel3D.GHOST_ALPHA = 0.5

-- Draw a character AGAIN wherever the ordinary draw LOST the depth test.
--
-- Honest occlusion is the point of this mode -- walk behind the Mart and the
-- Mart is genuinely in front of you -- but a player who cannot see their own
-- character has lost track of where they are standing, which the flat game
-- never allowed. So the figure is drawn a second time with the test
-- INVERTED: "greater" passes exactly where "lequal" failed, and LOVE hands
-- the compare straight to glDepthFunc, so the two are true complements.
-- Every texel of the sprite is therefore drawn once and once only -- solid
-- where it is visible, translucent where it is not -- with no seam where
-- they meet and no double-blending anywhere.
--
-- Nothing is drawn at all when nothing is in the way, and no code here ever
-- asks whether the player is occluded: the depth buffer already knows, and
-- the test is the question.
--
-- Depth WRITES are off. This pass is behind the scenery by definition, and
-- writing would file the hidden figure's depth in front of the building
-- hiding it -- the grass pass at the end of the frame reads that buffer.
--
-- The caller redraws through the ordinary character path, so the ghost keeps
-- the same mesh, matrix and camera-ward PULL as the real draw. The pull
-- matching is what keeps the leaning-over-a-near-wall case out of here: pull
-- already won that fight for the solid draw, so this pass finds nothing left
-- to paint and a character merely standing close to a wall does not shimmer
-- a ghost over it.
function Voxel3D.beginGhost()
  if not active then return end
  pcall(love.graphics.setDepthMode, "greater", false)
  love.graphics.setColor(1, 1, 1, Voxel3D.GHOST_ALPHA)
  if activeShader then
    ShaderState.send(activeShader, "ghostColor", Voxel3D.GHOST_COLOR)
    ShaderState.send(activeShader, "ghost", 1)
  end
end

-- Flatten whatever is drawn next to one solid colour, or nil to stop.
--
-- The same `ghost` path the silhouette uses, WITHOUT beginGhost's inverted
-- depth test and half alpha -- this is for something drawn normally that
-- simply wants to come out one colour, which is what a hit flash on a sprite
-- is. beginScene resets the uniform every frame, so a pass that forgets to
-- clear it cannot leak into the next one.
-- `amount` is how far toward that colour, 0..1; omitted is all the way.
-- Anything short of 1 leaves the sprite's own shading showing through, which
-- is the difference between a hit flash and a white cut-out.
function Voxel3D.flatten(color, amount)
  if not (active and activeShader) then return end
  local sh = activeShader
  if color then
    ShaderState.send(sh, "ghostColor", color)
    ShaderState.send(sh, "ghost", math.max(0, math.min(1, amount or 1)))
  else
    ShaderState.send(sh, "ghost", 0)
  end
end

-- ------------------------------------------------------- the water pass --
--
-- A reflective surface has to READ the frame it is being drawn into: the
-- colour of what is standing around it and the depth that says where. Both
-- are attachments of the target this pass is bound to, and a texture cannot
-- be sampled while it is one -- so for the length of the water draw the
-- frame is taken apart:
--
--   the COLOUR is copied to a mirror canvas, which is a texture like any
--   other and is what the reflection samples.
--
--   the DEPTH is simply detached. The water shader does the test itself
--   against the texture (see Water), which is the same comparison the
--   hardware would have made -- what it gives up is depth WRITES, and water
--   is flat, never overlaps itself, and has nothing drawn under it later.
--
-- `paint`, when given, is called with the MIRROR bound and the scene shader
-- set, to add things that must be REFLECTED without being composited yet.
--
-- The characters are the whole reason it exists. Gen 1 draws people over
-- the world and water is world, so the cast has to composite AFTER the
-- water -- but a reflection can only contain what was drawn BEFORE it, and
-- a lake with everyone standing beside it and nobody in it reads as glass.
-- Painting them into the mirror alone settles both: they are in the picture
-- the water reflects and not yet in the picture the water is drawn into.
--
-- They go down depth-TESTED and depth-WRITE-FREE. Tested, so a figure behind
-- a building is behind it in the reflection too; write-free because the very
-- next thing to read that buffer is the water's own depth test, and a cast
-- that had written to it would punch itself out of the water it is standing
-- beside.
--
-- Returns the two textures, or nil when there is nothing to hand over: no
-- readable depth canvas on this driver, or no pass open. A caller that gets
-- nil draws its water like ordinary terrain, which is what this mode always
-- did.
--
-- ------------------------------------------------ the planar mirror pass --

-- THE WORLD DRAWN A SECOND TIME, UPSIDE DOWN UNDER THE WATER.
--
-- WHY THIS EXISTS AT ALL, in one paragraph, because the mod already has a
-- reflection and this is not a replacement for it. The screen-space march
-- (see Water) can only reflect what is ON SCREEN, and worse than that: it
-- stops at the FIRST crossing, and a rising reflected ray crosses the ground
-- in front of a figure's feet before it ever reaches the pixels the figure
-- covers. Measured headless against this mod's own camera, curve and lean
-- over the bridge on Route 104, of ~100,000 water pixels marched a figure
-- standing on the bridge deck reflects on 0 of them and one standing at the
-- water's edge on 6 (both DERIVED, and the numbers Water's header already
-- carries). A mirror that cannot hold a person standing beside it is the
-- complaint this pass answers, and the only honest answer is to draw the
-- world again with its Y flipped and let the rasteriser find them.
--
-- WHAT IS IN IT is the caller's business -- `paint` draws whatever should be
-- reflected -- and VoxelScene states the list and why (drawPlanar).
--
-- THE PLANE. A planar reflection needs a PLANE, and this mode's water is a
-- heightfield of one-pixel columns over a flat sheet, at whatever height the
-- cell's own class recessed it to. There is therefore no single plane per
-- MAP: measured over every water-bearing layout in Hoenn, Route 104 carries
-- three surface heights and Route 120 five. There is very nearly one plane
-- per VIEW, which is the only scope a frame needs -- measured over every
-- camera window of the flat game's own 240x160 across the region, the
-- dominant height covers 98.9% of the water on screen on Route 104, 93.3%
-- in Lilycove and 85.8% on Route 120 (all DERIVED). So the caller names one
-- height per frame, and the water shader accepts this texture only on the
-- fragments whose own sheet stands at it -- everything else keeps the march
-- and the sky it already had. Nothing is ever reflected at the WRONG height:
-- what happens off-plane is that today's picture is what you get.
--
-- THE TARGET IS ITS OWN COLOUR AND DEPTH PAIR, not the frame's. The frame's
-- depth already holds the real world and is about to be READ by the water's
-- own test; a mirrored world written into it would occlude the lake it is
-- supposed to be seen in. Allocated lazily, like the march's mirror canvas,
-- so a session that never opens a reflective lake never pays for either.
--
-- Returns the texture, or nil when the pass cannot run -- no slot, no
-- canvas, or a driver that will not make the pair. A caller that gets nil
-- draws its water exactly as it did before this existed.
--
-- MUST be paired with endPlanar, which puts the frame back together.
function Voxel3D.beginPlanar(planeY, paint)
  if not (active and canvas and held and activeShader) then return nil end
  if type(planeY) ~= "number" then return nil end
  if not held.planar then
    -- voxfix3: dpiscale 1 -- held.w/h are framebuffer PIXELS and this pairs
    -- with planarDepth (newDepth, dpiscale 1); the default would be d^2 big
    local ok, c = pcall(love.graphics.newCanvas, held.w, held.h, { dpiscale = 1 })
    if not (ok and c) then return nil end
    pcall(c.setFilter, c, "nearest", "nearest")
    -- CLAMP, and it matters: the water shader samples this by the water
    -- fragment's own screen position nudged by the wave slope, which walks
    -- a texel or two off the edge at the frame's rim. Wrapped, that reads
    -- the opposite side of the reflection and stripes the far shore down
    -- the near one.
    pcall(c.setWrap, c, "clamp", "clamp")
    held.planar = c
  end
  if not held.planarDepth then
    held.planarDepth = newDepth(held.w, held.h)
    if not held.planarDepth then
      -- no depth means no occlusion in the mirror, which is not a softer
      -- reflection but a wrong one -- the far bank painted over the near
      -- one in mesh order. Refuse the pass instead.
      return nil
    end
  end
  if not pcall(love.graphics.setCanvas,
               { held.planar, depthstencil = held.planarDepth }) then
    pcall(love.graphics.setCanvas, depthTarget())
    return nil
  end
  -- Colour AND depth, both this canvas's own: unlike beginWater, which
  -- deliberately keeps the frame's depth so the march can test against it,
  -- this pass is a whole scene of its own and starts from nothing.
  -- Transparent black, so the water shader can tell "the mirror saw nothing
  -- here" from "the mirror saw something black" by alpha alone -- the sky
  -- over the far shore has to fall through to the painted sky, not to a
  -- hole in the lake.
  love.graphics.clear(0, 0, 0, 0, true, true)
  love.graphics.setDepthMode("lequal", true)
  love.graphics.setShader(activeShader)
  love.graphics.setColor(1, 1, 1, 1)
  ShaderState.send(activeShader, "mirror", { 1, planeY })
  Voxel3D.planarY = planeY
  Voxel3D.reflectionMatrix=Mat4.mul(Mat4.translate(0,2*planeY,0),Mat4.scale(1,-1,1))
  if paint then pcall(paint) end
  Voxel3D.reflectionMatrix=nil
  -- ...and the world the right way up again BEFORE anything else draws.
  -- Unconditionally and outside any success branch, for the reason endWater
  -- states: a frame that bails halfway through has to be put back together
  -- exactly like one that finished, or every pass after it draws mirrored.
  ShaderState.send(activeShader, "mirror", { 0, 0 })
  -- ...and the frame's own target back under the brush. A driver that
  -- refuses this leaves the pass with a texture nobody can safely draw
  -- against, so the frame gets nil and falls back to the reflection it had
  -- before this existed; endPlanar runs either way and tries again.
  if not pcall(love.graphics.setCanvas, depthTarget()) then return nil end
  pcall(love.graphics.setDepthMode, "lequal", true)
  return held.planar
end

-- Put the frame back: the scene's own target, its depth test, its shader.
-- Safe to call after a beginPlanar that returned nil.
function Voxel3D.endPlanar()
  Voxel3D.reflectionMatrix=nil
  if not active then return end
  pcall(love.graphics.setCanvas, depthTarget())
  pcall(love.graphics.setDepthMode, "lequal", true)
  love.graphics.setColor(1, 1, 1, 1)
  if activeShader then
    ShaderState.send(activeShader, "mirror", { 0, 0 })
    love.graphics.setShader(activeShader)
  end
end

-- Whether a planar pass can be opened in this frame at all: there is a live
-- scene and a driver that made a readable depth canvas for it. Callers ask
-- before they start moving canvases, the same way they ask depthReadable.
function Voxel3D.planarReady()
  return (active and held and held.depth) and true or false
end

-- MUST be paired with endWater, which puts the frame back together.
function Voxel3D.beginWater(paint)
  if not (active and canvas and held and held.depth) then return nil end
  if not held.mirror then
    -- voxfix3: dpiscale 1 -- bound with held.depth below, sized in pixels
    local ok, c = pcall(love.graphics.newCanvas, held.w, held.h, { dpiscale = 1 })
    if not (ok and c) then return nil end
    pcall(c.setFilter, c, "nearest", "nearest")
    pcall(c.setWrap, c, "clamp", "clamp")
    held.mirror = c
  end
  love.graphics.setShader()
  -- the frame's own depth rides along, so the paint below can test against
  -- it; the copy underneath switches the test off rather than detaching it
  local ok = pcall(love.graphics.setCanvas,
                   { held.mirror, depthstencil = held.depth })
  if not ok then
    pcall(love.graphics.setCanvas, depthTarget())
    return nil
  end
  love.graphics.setDepthMode("always", false)
  -- COLOUR only. The last two arguments are what keep the depth buffer the
  -- frame's rather than this canvas's: cleared here, the water's own depth
  -- test a few lines later would find nothing in front of anything and every
  -- lake would draw straight through the buildings standing in it.
  love.graphics.clear(0, 0, 0, 0, false, false)
  -- premultiplied over a cleared target is a straight copy: every channel
  -- lands exactly as it stood, including the alpha, so the mirror is the
  -- frame rather than the frame composited against something
  love.graphics.setBlendMode("alpha", "premultiplied")
  love.graphics.setColor(1, 1, 1, 1)
  love.graphics.draw(canvas)
  love.graphics.setBlendMode("alpha")
  if paint and activeShader then
    love.graphics.setDepthMode("lequal", false)
    love.graphics.setShader(activeShader)
    pcall(paint)
    love.graphics.setShader()
  end
  love.graphics.setDepthMode()
  -- and back to the scene canvas WITHOUT its depth: that texture is about
  -- to be read
  if not pcall(love.graphics.setCanvas, canvas) then
    pcall(love.graphics.setCanvas, depthTarget())
    return nil
  end
  return held.mirror, held.depth
end

-- Put the frame back: depth reattached, depth test and the scene shader as
-- the pass had them. Safe to call after a beginWater that returned nil.
function Voxel3D.endWater()
  if not active then return end
  pcall(love.graphics.setCanvas, depthTarget())
  pcall(love.graphics.setDepthMode, "lequal", true)
  love.graphics.setColor(1, 1, 1, 1)
  if activeShader then love.graphics.setShader(activeShader) end
end

-- Whether a reflective water pass can run in this frame at all -- there is
-- a depth texture to read. Callers use it to choose between the water
-- shader and an ordinary terrain draw before they start moving canvases.
function Voxel3D.depthReadable()
  return (active and held and held.depth) and true or false
end

-- Whether what is drawn next carries the voxel wireframe. false for the
-- length of a draw, true to put it back.
--
-- The wireframe reads a mesh's OWN model space and darkens its integer
-- planes (see VoxelGrid), which is only a wireframe because every mesh in
-- this mode is built ONE UNIT PER VOXEL: terrain in world pixels, a
-- character card in the sprite's own pixels. A mesh whose model space does
-- not mean that gets no wireframe out of the same shader -- it gets
-- whichever of its integer planes happen to fall inside it, which is a
-- stray line rather than a seam.
--
-- So this is not a style switch. It is how a mesh that is not on the voxel
-- grid says so, and the alternative -- rescaling such a mesh until its
-- units happen to be voxels -- would change what it IS to satisfy a
-- shading pass.
--
-- Sent rather than branched because the plain scene shader has no such
-- uniform, and the send simply does not take there -- which is right: with
-- no wireframe compiled in there is nothing to suppress.
function Voxel3D.seams(on)
  if not (active and activeShader) then return end
  ShaderState.send(activeShader, "gridDark",
        on and VoxelGrid.DARK or 0)
end

-- Whether what is drawn next may consult the glass mask. false for the
-- length of a sprite-sheet pass, true to put it back.
--
-- Same shape as seams(), for the same reason: the mask means "this ATLAS
-- texel is window glass", so it is only an answer for meshes textured from
-- the tileset atlas. A sprite sheet's coordinates land wherever they land
-- on it, and at night that painted lamplight stripes down whoever was
-- standing in the wrong part of their own sheet.
function Voxel3D.glass(on)
  if not (active and activeShader) then return end
  ShaderState.send(activeShader, "glassOn", on and 1 or 0)
end

function Voxel3D.endGhost()
  if not active then return end
  pcall(love.graphics.setDepthMode, "lequal", true)
  love.graphics.setColor(1, 1, 1, 1)
  -- back to ordinary shading before anything else draws; leaving it set
  -- would flatten the grass pass that follows into one grey sheet
  if activeShader then
    ShaderState.send(activeShader, "ghost", 0)
  end
end

-- -------------------------------------------------------------- shadows --

-- The sun. One direction, shared by everything that needs to know where
-- the light comes from: the shadow map, the flat fallback below, and the
-- baked contact shading in ChunkMesher. Both shears are negative, which
-- hangs it in the SOUTHEAST and throws every shadow northwest -- up and to
-- the left on screen.
Voxel3D.SHADOW_KX = ShadowMap.KX   -- west drift per pixel of height
Voxel3D.SHADOW_KZ = ShadowMap.KZ   -- north drift per pixel of height
Voxel3D.SHADOW_EPS = 0.25     -- float above the ground to dodge z-fighting
Voxel3D.SHADOW_ALPHA = 0.40   -- how far into black a shadowed surface goes

-- Whether real shadows are running this frame. False headless and on any
-- driver the sun pass could not start on, which is when VoxelScene falls
-- back to the flat decals below.
function Voxel3D.shadowsActive()
  return ShadowMap.active()
end

-- The upright card a character presents to the sun: its 16x16 sprite quad
-- (corners (0,0,0)..(16,16,0), feet at y = 0) standing on the middle of
-- the cell whose top-left is world (px, py), feet at height `y`.
--
-- This is the caster the shadow pass draws -- deliberately NOT the leaning
-- slab the camera sees. The slab tips back by the camera's pitch to read
-- face-on, which is a trick played on the viewer; letting the sun see it
-- too would shrink every shadow to nothing as the camera flattened toward
-- top-down. The sun sees the figure standing up, at every tilt.
--
-- The z-flatten matters when this is used the other way round, as the
-- lookup transform a lit slab reads its own shadowing with (Voxel3D.draw's
-- `sunModel`): it collapses the slab's side relief onto the card plane, so
-- every vertex asks about the exact surface the sun recorded rather than
-- one a few pixels behind it, and a figure cannot fringe itself. On the
-- caster itself it is a no-op -- that quad is already flat.
-- `half` is the CARD's half-width and `anchor` the middle of the footprint it
-- stands on -- the pair VoxelScene.billboardMatrix leans, so that the record
-- the sun files and the transform a lit card reads its own shadowing with
-- describe the same rectangle. Both default to 8, which is the 16px walker
-- this was written for and is what every caller that passes neither still
-- gets, to the arithmetic operation.
function Voxel3D.casterMatrix(px, py, y, mirror, half, anchor)
  half = half or 8
  anchor = anchor or half
  local m = Mat4.translate(px + anchor, y, py + anchor)
  if mirror then m = Mat4.mul(m, Mat4.scale(-1, 1, 1)) end
  return Mat4.mul(Mat4.mul(m, Mat4.translate(-half, 0, 0)),
                  Mat4.scale(1, 1, 0))
end

-- FALLBACK ONLY (no shadow map: headless, or a driver that cannot make the
-- canvas). Character drop shadows as decals -- the sprite frame squashed
-- flat onto its ground plane and drawn translucent black. It can only ever
-- paint the floor, which is the whole reason ShadowMap exists.
--
-- Flattening is measured from the ground plane, so a hop slides the whole
-- shadow along the sun line while it stays glued to the ground -- the
-- classic jump-shadow tell.
function Voxel3D.shadowMatrix(px, py, gh, lift, mirror, half, anchor)
  local card = Voxel3D.casterMatrix(px, py, gh + (lift or 0), mirror,
                                    half, anchor)
  -- flatten about the ground plane: y' = 0, x/z shear by height above it
  local squash = { 1, Voxel3D.SHADOW_KX, 0, 0,
                   0, 0,                 0, 0,
                   0, Voxel3D.SHADOW_KZ, 1, 0,
                   0, 0,                 0, 1 }
  local m = Mat4.mul(squash, Mat4.mul(Mat4.translate(0, -gh, 0), card))
  return Mat4.mul(Mat4.translate(0, gh + Voxel3D.SHADOW_EPS, 0), m)
end

-- The decal pass draws between terrain and characters: depth-tested so a
-- building still hides a shadow behind it, but NOT depth-writing -- the
-- grass tufts drawn at the end of the frame must keep beating the ground
-- plane, and one quad per entity has no self-overlap to guard against.
function Voxel3D.beginShadows()
  if not active then return end
  pcall(love.graphics.setDepthMode, "lequal", false)
  love.graphics.setColor(0, 0, 0, Voxel3D.SHADOW_ALPHA)
end

function Voxel3D.endShadows()
  if not active then return end
  pcall(love.graphics.setDepthMode, "lequal", true)
  love.graphics.setColor(1, 1, 1, 1)
end

-- ----------------------------------------------------------- a ground decal
--
-- The depth mode beginShadows uses, WITHOUT its colour: depth-TESTED so the
-- world still hides what is behind it, and never depth-WRITING.
--
-- The write half is the load-bearing half, and it is why this exists as its
-- own pair rather than as a reuse of beginShadows.  A pass that writes no
-- depth leaves the buffer exactly as it found it, so EVERY pass drawn after
-- it meets the depth it would have met had this one never run -- and simply
-- paints over the decal wherever it is opaque.  That is how a character card
-- occludes a water ripple lying on the cell the character is standing in
-- (VoxelScene.drawRipples): not by winning a depth test against the ring, but
-- because the ring put nothing in the buffer to win against and the card is
-- rasterised second.
--
-- beginShadows cannot be borrowed for it because it also sets the colour to
-- translucent black, which is right for a drop shadow and turns a ripple
-- sheet into a smudge.  The two share one line of implementation and nothing
-- else; splitting them keeps the shadow pass's colour out of every future
-- caller that just wants a decal.
function Voxel3D.beginDecal()
  if not active then return end
  pcall(love.graphics.setDepthMode, "lequal", false)
end

-- Back to the ordinary test-and-write every other pass runs under.
function Voxel3D.endDecal()
  if not active then return end
  pcall(love.graphics.setDepthMode, "lequal", true)
end

-- Draw one mesh with `model` (a Mat4) applied. Texture may be nil to keep
-- whatever the mesh already carries. `pull` moves every vertex toward the
-- eye along its own ray (see the shader) -- the artifact-free depth bias
-- the character and grass passes ride in front of the terrain.
--
-- `sunModel` is where the SHADOW PASS put this same geometry, and defaults
-- to `model` because for everything but a character the two are one matrix.
-- A character is drawn leaning and cast upright, so it must hand over the
-- upright transform or it reads its own shadow as falling on itself.
function Voxel3D.draw(mesh, texture, model, pull, sunModel)
  if not (active and mesh) then return end
  local parts = type(mesh) == "table" and mesh.parts
  -- Culling must see the reflected world too; the shader mirrors only Y.
  local cullModel=Voxel3D.reflectionMatrix and Mat4.mul(Voxel3D.reflectionMatrix,model or IDENTITY) or model
  -- OFF SCREEN IS NOT DRAWN.
  --
  -- Measured with this frame's own matrix: standing in Lilycove, six
  -- connected neighbour maps are submitted every frame and all six are
  -- outside the view -- 3,169,482 quads of terrain against the city's own
  -- 237,672. On Route 119 it is five of five and 4,730,470 against
  -- 2,979,507. Nothing had ever asked.
  --
  -- Only meshes with a registered box are tested (ChunkMesher stamps the
  -- map's own footprint on them), so grass, flowers, figures, the battle
  -- cards, the pokedex and the horde's gun are untouched -- and the current
  -- map's own mesh always straddles the frustum, so this never removes what
  -- the player is standing on.
  --
  -- ...EXCEPT UNDER THE WORLD CURVE, where it is switched off entirely.
  -- The bend is a vertex-shader displacement applied AFTER this matrix, and
  -- it moves geometry DOWN by an amount that grows with distance -- so a
  -- box tested unbent can sit above the frustum while the geometry inside
  -- it has been dropped into view. The sun pass has no such problem and
  -- keeps its cull (see ShadowMap.draw): WorldCurve's own note records that
  -- the light frustum never moves and the bend carries the shadow with it.
  if (Voxel3D.curveK or 0) <= 0
     and MeshBounds.hidden(mesh, Voxel3D.vp, cullModel) then
    return
  end
  -- the variant beginScene actually bound, not whichever one is default:
  -- sending a uniform to the other shader would go nowhere
  local sh = activeShader
  if not sh then return end
  if texture and not parts then mesh:setTexture(texture) end
  -- LOVE defaults matrix uniforms to column-major; Mat4 is row-major
  ShaderState.send(sh, "model", "row", model or IDENTITY)
  ShaderState.send(sh, "sunModel", "row", sunModel or model or IDENTITY)
  ShaderState.send(sh, "pull", pull or 0)
  if parts then V.require("MeshBatch").draw(mesh, texture, Voxel3D.vp, cullModel, Voxel3D.curveK, Voxel3D.curveX, Voxel3D.curveZ)
  else love.graphics.draw(mesh) end
  if parts and mesh.stamps and #mesh.stamps>0 then
    local instanced=Voxel3D.shader(V.require("VoxelGrid").enabled(),true)
    if not V.require("HullBatch").instanced(mesh,texture,Voxel3D.vp,cullModel,
       Voxel3D.curveK,Voxel3D.curveX,Voxel3D.curveZ,sh,instanced) then
      V.require("HullBatch").draw(mesh,model,sunModel or model,function(hull,pose,sun)
        Voxel3D.draw(hull,texture,pose,pull,sun)
      end)
    end
  end
end

-- Project a world point to canvas pixels: returns (x, y, scale), or nil
-- when the point is behind the camera. `scale` is how much bigger a thing
-- at that depth appears than one at the focus point, so a caller can size
-- with it -- or ignore it and draw unscaled, which is what tilt mode's
-- billboards do.
--
-- This is what lets the overworld's FX closures (the "!" bubble, the heal
-- machine, the Fly bird, the fishing rod) draw in voxel mode completely
-- unchanged: they stay ordinary 2D draws, anchored to wherever their ground
-- point lands under the same camera the 3D pass used.
function Voxel3D.project(wx, wy, wz)
  local m = Voxel3D.vp
  if not m then return nil end
  -- the same drop the vertex shader applies, or every FX anchored to a
  -- ground point floats off its own feet the moment that ground bends
  wy = wy - WorldCurve.drop(Voxel3D.curveK or 0, Voxel3D.curveX or 0,
                            Voxel3D.curveZ or 0, wx, wz)
  local cx = m[1] * wx + m[2] * wy + m[3] * wz + m[4]
  local cy = m[5] * wx + m[6] * wy + m[7] * wz + m[8]
  local cw = m[13] * wx + m[14] * wy + m[15] * wz + m[16]
  if cw <= 1e-6 then return nil end
  -- viewProjection already flipped clip-space Y into LOVE's Y-down canvas
  -- convention, so both axes map the same way here -- no second flip
  local x = (cx / cw * 0.5 + 0.5) * canvasW
  local y = (cy / cw * 0.5 + 0.5) * canvasH
  return x, y, (Voxel3D.focusW or cw) / cw
end

-- Re-bind the scene canvas for ordinary 2D drawing (no depth test), so
-- screen-space overlays can be composited into the same image the 3D pass
-- just filled. Pairs with endScene, which unbinds it.
function Voxel3D.beginOverlay()
  if not canvas then return false end
  love.graphics.setShader()
  love.graphics.setDepthMode()
  local ok = pcall(love.graphics.setCanvas, canvas)
  if not ok then return false end
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

-- Close the overlay begun by beginOverlay.
function Voxel3D.endOverlay()
  love.graphics.setCanvas()
  active, activeShader = false, nil
end

-- End the pass and hand back the rendered canvas.
function Voxel3D.endScene()
  if not active then return nil end
  love.graphics.setShader()
  love.graphics.setDepthMode()
  love.graphics.setMeshCullMode("none")
  love.graphics.setCanvas()
  active, activeShader = false, nil
  return canvas
end

function Voxel3D.canvas()
  return canvas
end

-- The bound canvas's pixel size, for a pass that has to work in screen
-- coordinates (the water's reflection marches in them).
function Voxel3D.size()
  return canvasW, canvasH
end

-- Drop the GPU objects (window resize, hot reload).
function Voxel3D.invalidate()
  for name, slotHeld in pairs(slots) do
    releaseSlot(slotHeld)
    slots[name] = nil
  end
  canvas, canvasW, canvasH = nil, 0, 0
  held = nil
  -- the VR sky's disc mesh belongs to this context like the canvases do
  if discMesh and discMesh.release then pcall(discMesh.release, discMesh) end
  discMesh = nil
  ShadowMap.invalidate()
  -- the sky is part of this pass and holds a shader of its own
  Sky.invalidate()
  -- and so does the water, for the same reason
  V.require("Water").invalidate()
  -- and the glass masks are textures of this context too
  GlassMask.invalidate()
end

return Voxel3D
