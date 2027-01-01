-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- POKEMON COLOSSEUM GRAPHICS SETTINGS (graphics rounds 1-3).
--
-- The model only: the list of settings, the LOW / MEDIUM / HIGH presets, the
-- next-gen switches, what the player saved, and the effective values the
-- renderer reads (render/gfx/Gfx). No love.graphics here, so the tests run
-- it under plain Lua.
--
-- Saved per user in the save folder: colosseum_gfx.lua (a Lua table, written
-- and read back as data). The launcher's per-game settings and the game's own
-- GFX screen both edit the same file (src/ui/colosseum/GfxOptions).
--
-- A setting is either part of the presets (`preset = true`: choosing LOW /
-- MEDIUM / HIGH sets it; changing it by hand turns the preset into CUSTOM)
-- or personal (frame cap, v-sync, FOV, UI scale, the overlay, the next-gen
-- switches), which no preset touches.
--
-- docs/colosseum/GRAPHICS.md has what each one does and costs.

local S = {}

S.PATH = "colosseum_gfx.lua"
S.VERSION = 2 -- ngdefault1: 2 = NEXT-GEN MODE on by default everywhere (a version-1 file moves to ON once: S.migrate)

local ON_OFF = { [false] = "OFF", [true] = "ON" }

-- section, id, label, values, labels, preset (bool), live ("now" | "room": the
-- next room load), note
S.SCHEMA = {
  { section = "DISPLAY", id = "preset", label = "PRESET", values = { "low", "medium", "high", "custom" },
    labels = { low = "LOW", medium = "MEDIUM", high = "HIGH", custom = "CUSTOM" },
    note = "LOW suits phones, HIGH a desktop GPU. Changing a row below makes it CUSTOM." },
  { section = "DISPLAY", id = "resolution", label = "3D RESOLUTION", preset = true,
    values = { 0, 360, 480, 540, 720, 900, 1080, 1440, 2160 },
    labels = { [0] = "WINDOW", [360] = "360p", [480] = "480p", [540] = "540p", [720] = "720p", [900] = "900p",
      [1080] = "1080p", [1440] = "1440p", [2160] = "2160p" },
    note = "Caps the height the 3D scene is drawn at; the menus stay sharp." },
  { section = "DISPLAY", id = "renderScale", label = "RENDER SCALE", preset = true,
    values = { 0.5, 0.6, 0.75, 0.85, 1.0, 1.25, 1.5, 2.0 },
    note = "Times the window (or the 3D RESOLUTION cap). Above 100% is supersampling." },
  { section = "DISPLAY", id = "autoScale", label = "AUTO RENDER SCALE", values = { "auto", "off", "on" }, -- droid60 (render/gfx/GfxAuto60)
    labels = { auto = "AUTO (PHONES ONLY)", off = "OFF", on = "ON" },
    note = "Only when a place misses the frame rate cap for a second: the 3D picture gets a little smaller (6% steps, never under 70%) and grows back. Menus stay sharp and no effect is turned off." },
  { section = "DISPLAY", id = "upscale", label = "UPSCALE", preset = true, values = { "bilinear", "sharpen", "fsr", "nearest" },
    labels = { bilinear = "SMOOTH", sharpen = "SMOOTH + SHARPEN", fsr = "EDGE-ADAPTIVE (FSR1-STYLE)", nearest = "PIXELS" },
    note = "How a scene drawn below window size is enlarged. SHARPEN and EDGE-ADAPTIVE are hand-written filters, not AI." },
  { section = "DISPLAY", id = "fpsCap", label = "FRAME RATE CAP", preset = true, values = { 30, 60, 120, 0 },
    labels = { [30] = "30", [60] = "60", [120] = "120", [0] = "MAX (160)" },
    note = "Paced by the app's frame limiter (160 at most); V-SYNC can hold it lower." },
  { section = "DISPLAY", id = "vsync", label = "V-SYNC", values = { "on", "off", "adaptive" },
    labels = { on = "ON", off = "OFF", adaptive = "ADAPTIVE" } },
  { section = "DISPLAY", id = "uiScale", label = "UI SCALE", values = { 0.75, 0.9, 1.0, 1.15, 1.3, 1.5 },
    note = "The field's top bar, stick and HUD, this screen and the overlay." },
  -- graphics round 10 (render/gfx/GfxHud10)
  { section = "DISPLAY", id = "hudLayout", label = "HUD LAYOUT", values = { "wide", "game" },
    labels = { wide = "WIDESCREEN (EDGES)", game = "GAME (4:3 FRAME)" },
    note = "WIDESCREEN: on a wide screen the battle HP boxes keep the game's distance to the screen's edges; menus and messages stay centred. GAME: everything inside the centred 4:3 frame." },
  { section = "DISPLAY", id = "crispUi", label = "CRISP UI", values = { "auto", "off", "on" },
    labels = { auto = "AUTO (NOT ON PHONES)", off = "OFF (GAME ATLASES)", on = "ON" },
    note = "Menus, windows and fonts drawn from sharp copies of the game's own art (an edge-aware scaler, no AI), so they stay crisp on big screens." },
  { section = "DISPLAY", id = "perf", label = "PERFORMANCE OVERLAY", values = { "off", "fps", "full" },
    labels = { off = "OFF", fps = "FPS", full = "FULL" } },
  -- graphics round 8: the shader variants compiled together (one pause after a room load / a settings
  -- change) instead of one 0.2 - 0.4 s hitch each time a new model size first shows up
  { section = "DISPLAY", id = "shaderWarm", label = "SHADER WARM-UP", values = { false, true }, labels = ON_OFF,
    note = "Builds every shader variant the current settings need at once (after a room load or a change) instead of on first use mid-play." },

  { section = "TEXTURES", id = "texQuality", label = "TEXTURE SIZE", preset = true, values = { "half", "full" },
    labels = { half = "HALF (PHONE)", full = "FULL" }, live = "room" },
  { section = "TEXTURES", id = "filter", label = "FILTERING", preset = true, values = { "nearest", "bilinear", "trilinear" },
    labels = { nearest = "NEAREST", bilinear = "BILINEAR", trilinear = "TRILINEAR" } },
  { section = "TEXTURES", id = "anisotropy", label = "ANISOTROPY", preset = true, values = { 1, 2, 4, 8, 16 },
    labels = { [1] = "OFF", [2] = "2x", [4] = "4x", [8] = "8x", [16] = "16x" } },
  { section = "TEXTURES", id = "mipmaps", label = "MIPMAPS", preset = true, values = { false, true }, labels = ON_OFF },

  { section = "SCENE", id = "msaa", label = "MSAA", preset = true, values = { 0, 2, 4, 8 },
    labels = { [0] = "OFF", [2] = "2x", [4] = "4x", [8] = "8x" } },
  { section = "SCENE", id = "shadows", label = "SHADOWS", preset = true, values = { "off", "blob", "map" },
    labels = { off = "OFF", blob = "BLOB", map = "SHADOW MAP" } },
  { section = "SCENE", id = "shadowRes", label = "SHADOW MAP SIZE", preset = true, values = { 512, 1024, 2048, 4096 } },
  { section = "SCENE", id = "cascades", label = "SHADOW CASCADES", preset = true, values = { 1, 2 },
    labels = { [1] = "1", [2] = "2 (OUTDOORS)" }, note = "Two shadow maps outdoors: a sharp one near the camera, a wide one further out." },
  -- graphics round 9 (checked against the real game in Dolphin)
  { section = "SCENE", id = "roomShadows", label = "ROOM SHADOWS", values = { "game", "cast" },
    labels = { game = "GAME (BAKED)", cast = "CAST FROM ROOMS" },
    note = "GAME: rooms and battle stages keep the shadows the game painted into them; only people, POKeMON and props cast (the real game shows no stadium shadow). CAST: room walls and roofs cast too." },
  { section = "SCENE", id = "roomLights", label = "ROOM LIGHTS", preset = true, values = { false, true },
    labels = { [false] = "OFF", [true] = "FROM THE DISC" },
    note = "Each room's own lights (ambient, sun, lamps, spots) on the surfaces the game lights. Needs the round-38 import." },
  { section = "SCENE", id = "fog", label = "FOG", preset = true, values = { false, true }, labels = ON_OFF,
    note = "The fog a room or event camera sets on the disc (few have one)." },
  -- graphics round 3
  { section = "SCENE", id = "lightAnim", label = "ANIMATED LIGHTS", preset = true, values = { false, true }, labels = ON_OFF,
    note = "The room lights' own clips (the lab's alarm, event lamps) when the game's scripts play them." },
  { section = "SCENE", id = "matColours", label = "MATERIAL COLOURS", values = { "r36", "game" },
    labels = { r36 = "ROUND 36 (TEXTURE x VERTEX x MATERIAL)", game = "GAME RULES (GX COLOUR SOURCE)" },
    note = "GAME RULES: each material takes its colour from the source its render mode names, as the GameCube does." },
  -- graphics round 10 (render/gfx/GfxTev)
  { section = "SCENE", id = "tevColours", label = "TEV COLOURS", values = { "game", "off" },
    labels = { game = "GAME (TEXTURE COLOUR STAGE)", off = "OFF (ROUND 9)" },
    note = "GAME: textures the game tints in its TEV colour stage (lab and garage panels, lamps, glows) take the tint and its pulse, as the GameCube draws them." },
  -- graphics round 11 (render/gfx/GfxLayers)
  { section = "SCENE", id = "tobjLayers", label = "TEXTURE LAYERS", values = { "game", "off" },
    labels = { game = "GAME (EVERY TOBJ)", off = "OFF (BASE MAP ONLY)" },
    note = "GAME: materials that stack several textures (Spinda's eyes, Groudon, Rayquaza, the domes) draw every layer with the game's colour and alpha ops." },
  { section = "SCENE", id = "ptBlend", label = "PARTICLE BLENDING", values = { "r35", "game" },
    labels = { r35 = "ROUND 35 (ALPHA / ADD)", game = "GAME RULES (KIND BITS)" },
    note = "GAME RULES: each particle's blend from its kind bits 22-23 (alpha, add, subtract, multiply), as the game's draw code reads them." },
  { section = "SCENE", id = "previewAa", label = "3D PREVIEWS AA", preset = true, values = { 0, 2, 4, 8 },
    labels = { [0] = "OFF", [2] = "2x", [4] = "4x", [8] = "8x" },
    note = "MSAA on the P*DA, the summary / storage POKeMON and the other 3D pictures in menus." },
  { section = "SCENE", id = "drawDistance", label = "DRAW DISTANCE", preset = true, values = { 0.4, 0.6, 0.8, 1.0 } },
  { section = "SCENE", id = "lod", label = "CHARACTER DISTANCE", preset = true, values = { 150, 300, 600, 0 },
    labels = { [150] = "NEAR", [300] = "MID", [600] = "FAR", [0] = "ALL" },
    note = "People further than this from the camera's target are not drawn." },
  { section = "SCENE", id = "particles", label = "PARTICLES", preset = true, values = { 0.25, 0.5, 0.75, 1.0 } },
  { section = "SCENE", id = "heatShimmer", label = "HEAT SHIMMER (MIRAGE)", values = { true, false }, labels = ON_OFF, -- weather2: COLOSSEUM+ extreme-heat areas (plus/weather/WeatherPost2)
    note = "The heat shimmer and mirage pools over the hottest HEART OF ORRE flats (never on LOW)." }, -- cprename1
  { section = "SCENE", id = "fov", label = "FIELD OF VIEW", values = { 35, 40, 45, 50, 55, 60, 70 },
    note = "The walking camera (45 is the port's default); scene and battle cameras keep the game's own." },

  { section = "POST", id = "bloom", label = "BLOOM", preset = true, values = { false, true }, labels = ON_OFF },
  -- graphics round 9
  { section = "POST", id = "bloomMode", label = "BLOOM FROM", values = { "game", "r1" },
    labels = { game = "HIGHLIGHTS ONLY", r1 = "ROUND 1 (SOFT)" },
    note = "HIGHLIGHTS ONLY: only what is brighter than the game's white glows (lights, sun glints); a white floor keeps the game's brightness. ROUND 1 lifted bright surfaces too." },
  -- graphics round 10 (render/gfx/GfxMood10)
  { section = "POST", id = "areaMood", label = "AREA MOOD", values = { "off", "game" },
    labels = { off = "OFF", game = "FROM REAL-GAME CAPTURES" },
    note = "A per-area colour balance matched to captures of the real game (only areas that were captured; the rest stay neutral). Applied with the tone-map pass (HIGH and next-gen)." },
  { section = "POST", id = "tonemap", label = "TONE MAPPING", preset = true, values = { "off", "neutral", "aces" },
    labels = { off = "OFF", neutral = "NEUTRAL", aces = "FILMIC (ACES FIT)" } },
  { section = "POST", id = "grade", label = "COLOUR GRADE", preset = true, values = { false, true }, labels = ON_OFF },
  { section = "POST", id = "fxaa", label = "FXAA", preset = true, values = { false, true }, labels = ON_OFF },
  { section = "POST", id = "sharpen", label = "SHARPEN", preset = true, values = { 0, 0.25, 0.5 },
    labels = { [0] = "OFF", [0.25] = "LOW", [0.5] = "HIGH" } },

  { section = "NEXT-GEN", id = "nextgen", label = "NEXT-GEN MODE", values = { false, true }, labels = ON_OFF,
    note = "On by default on every platform (phones and the Switch start with cheaper settings of the same effects; phones and tablets with 4 GB of memory start with it off). Adds the effects below on top of the preset; each one can be turned off." }, -- ngdefault1
  -- graphics round 9
  { section = "NEXT-GEN", id = "ngStyle", label = "NEXT-GEN STYLE", values = { "remaster", "enhanced" },
    labels = { remaster = "REMASTER (FAITHFUL)", enhanced = "ENHANCED (ROWS AS SET)" },
    note = "REMASTER: the next-gen effects tuned to keep the real game's look (checked in Dolphin): gentler relief, softer AO, rim light on people and POKeMON. Rows you change yourself still win. ENHANCED: every row exactly as set." },
  { section = "NEXT-GEN", id = "ngLighting", label = "PER-PIXEL LIGHTING", values = { false, true }, labels = ON_OFF },
  { section = "NEXT-GEN", id = "ngNormals", label = "SURFACE DETAIL", values = { false, true }, labels = ON_OFF,
    note = "Bumps worked out from each texture's own brightness at run time." },
  { section = "NEXT-GEN", id = "ngSpecular", label = "SPECULAR", values = { false, true }, labels = ON_OFF },
  { section = "NEXT-GEN", id = "ngShadows", label = "SOFT SHADOW MAPS", values = { "off", "characters", "all" },
    labels = { off = "OFF", characters = "CHARACTERS", all = "CHARACTERS + ROOM" } },
  { section = "NEXT-GEN", id = "ngSsao", label = "AMBIENT OCCLUSION (SSAO)", values = { "off", "low", "high" },
    labels = { off = "OFF", low = "LOW", high = "HIGH" } },
  { section = "NEXT-GEN", id = "ngSsr", label = "SCREEN-SPACE REFLECTIONS", values = { "off", "low", "high" },
    labels = { off = "OFF", low = "LOW", high = "HIGH" },
    note = "Ray-marched in the depth buffer (screen space): only what is on screen can be reflected." },
  { section = "NEXT-GEN", id = "ngDof", label = "DEPTH OF FIELD (SCENES)", values = { false, true }, labels = ON_OFF },
  { section = "NEXT-GEN", id = "ngAa", label = "ANTI-ALIASING", values = { "fxaa", "taa" },
    labels = { fxaa = "FXAA", taa = "TAA (TEMPORAL)" },
    note = "TAA: a jittered camera blended over frames with reprojection and neighbourhood clamping." },
  { section = "NEXT-GEN", id = "ngParticles", label = "PARTICLES IN THE SCENE", values = { false, true }, labels = ON_OFF,
    note = "Move effects drawn inside the 3D pass: soft against walls and floors, glows bright enough to bloom." },
  { section = "NEXT-GEN", id = "ngAmbient", label = "SCENE AMBIENT", values = { false, true }, labels = ON_OFF,
    note = "Shadowed corners pick up the scene's own average colour (a one-sample image-based ambient)." },
  { section = "NEXT-GEN", id = "ngExposure", label = "EXPOSURE", values = { 0.8, 0.9, 1.0, 1.1, 1.25 } },
  -- graphics round 3
  { section = "NEXT-GEN", id = "ngRoomSpec", label = "ROOM LIGHT SPECULAR", values = { false, true }, labels = ON_OFF,
    note = "A highlight from every room light the game marks specular (its 0x08 flag), lamps included." },
  { section = "NEXT-GEN", id = "ngPcss", label = "CONTACT-HARDENING SHADOWS", values = { false, true }, labels = ON_OFF,
    note = "PCSS-style: shadows sharp where they touch, softer further from the caster (12 + 16 taps)." },
  { section = "NEXT-GEN", id = "ngSpotShadows", label = "SPOT LIGHT SHADOWS", values = { false, true }, labels = ON_OFF,
    note = "The strongest spot light near the camera casts its own shadow map (people and props)." },
  { section = "NEXT-GEN", id = "ngMotion", label = "MOTION VECTORS (TAA)", values = { false, true }, labels = ON_OFF,
    note = "People and POKeMON write their own motion, so TAA follows them instead of smearing." },
  { section = "NEXT-GEN", id = "ngCharShade", label = "CHARACTER SHADING", values = { false, true },
    labels = { [false] = "GAME", [true] = "RIM + GLOSS" },
    note = "Optional: a rim light, skin gloss and a cloth sheen on people and POKeMON (classified from each texel)." },
  -- graphics round 4
  { section = "NEXT-GEN", id = "ngHighlights", label = "HIGHLIGHTS", values = { "r3", "physical" },
    labels = { r3 = "ROUND 3", physical = "PHYSICAL" },
    note = "PHYSICAL: Fresnel-weighted, energy-normalised highlights (4 % on paint, a metal's own colour), softly capped." },
  { section = "NEXT-GEN", id = "ngClipGuard", label = "HIGHLIGHT GUARD", values = { false, true }, labels = ON_OFF,
    note = "Lowers the exposure a little, over a second, when a large part of the picture would clip to white." },
  { section = "NEXT-GEN", id = "ngTexMaps", label = "ENHANCED TEXTURE MAPS", values = { false, true }, labels = ON_OFF,
    note = "When ENHANCED TEXTURES made normal / roughness / AO maps for a texture, they replace the guessed bumps and gloss." },
  -- graphics round 5 (render/gfx/GfxSurface, GfxHeight)
  { section = "NEXT-GEN", id = "ngSurfMaps", label = "SURFACE MAPS", values = { "off", "r4", "store", "runtime" },
    labels = { off = "OFF", r4 = "ROUND 4 (AS BAKED)", store = "ENHANCED STORE", runtime = "RUN TIME (GROOVE-AWARE)" },
    note = "Height + normals on walls and floors. RUN TIME finds mortar and grooves in every texture (light or dark lines alike); ENHANCED STORE uses the baked maps." },
  { section = "NEXT-GEN", id = "ngParallax", label = "PARALLAX", values = { "off", "parallax", "shadow" },
    labels = { off = "OFF", parallax = "PARALLAX", shadow = "PARALLAX + SELF-SHADOW" },
    note = "Parallax occlusion mapping: a short ray march in the height map (texture space, not ray tracing); the self-shadow marches towards the sun / key light. Cost (RTX 3060, Phenac plaza): about 0.3 - 0.5 ms with self-shadow at 24 steps; turn it off on weak GPUs." },
  { section = "NEXT-GEN", id = "ngSurfDepth", label = "SURFACE DEPTH", values = { 0.5, 1.0, 1.5, 2.0 } },
  { section = "NEXT-GEN", id = "ngPomSteps", label = "PARALLAX STEPS", values = { 8, 12, 16, 24 },
    note = "Height-map samples per pixel (the self-shadow takes about half as many)." },
  { section = "NEXT-GEN", id = "ngRelief", label = "BAKED SURFACE RELIEF", values = { false, true }, labels = ON_OFF,
    note = "Surfaces the game lights in advance (most towns) are re-lit by the surface normals against the sun, keeping the game's colours." },
  { section = "NEXT-GEN", id = "ngAoMix", label = "SURFACE AO + SSAO", values = { "stack", "min" },
    labels = { stack = "MULTIPLY (ROUND 4)", min = "MIN + MULTI-BOUNCE" },
    note = "MIN: the darker of the map's AO and SSAO counts once, lightened by the surface colour, instead of both stacking." },
  -- graphics round 6 (render/gfx/GfxMatClass, GfxPbr6, GfxMapCache)
  { section = "NEXT-GEN", id = "ngMaterials", label = "MATERIALS", values = { false, true },
    labels = { [false] = "GUESSED PER TEXEL (ROUND 5)", [true] = "PER MATERIAL KIND" },
    note = "Roughness, metal, highlights and reflections by kind (metal, water, glass, wood, ground, skin, cloth, POKeMON), told from each part's flags and texture." },
  { section = "NEXT-GEN", id = "ngWater", label = "WATER", values = { "off", "ripples", "ssr" },
    labels = { off = "AS PAINTED", ripples = "RIPPLES", ssr = "RIPPLES + REFLECTIONS" },
    note = "Animated ripple normals on the game's water, written to the depth buffer so screen-space reflections land on it (screen space, not ray tracing)." },
  { section = "NEXT-GEN", id = "ngCharDetail", label = "CHARACTER DETAIL", values = { "off", "normals", "sheen" },
    labels = { off = "OFF", normals = "NORMALS", sheen = "NORMALS + SHEEN" },
    note = "People and POKeMON: fine normal detail from their own textures (no parallax), a skin and cloth sheen; POKeMON stay matte." },
  { section = "NEXT-GEN", id = "ngReliefLight", label = "RELIEF LIGHT", values = { "key", "strong", "sun" },
    labels = { key = "KEY LIGHT (ROUND 5)", strong = "STRONG", sun = "ROOM SUN (STRONG)" },
    note = "How strongly baked town surfaces show their relief. ROOM SUN uses the room's own directional light when it has one." },
  { section = "NEXT-GEN", id = "ngPomDepth", label = "PARALLAX DEPTH", values = { false, true },
    labels = { [false] = "COLOUR ONLY", [true] = "WRITTEN TO DEPTH" },
    note = "The parallax relief also moves the depth buffer, so SSAO, reflections and contact shadows see the grooves." },
  { section = "NEXT-GEN", id = "ngMapVote", label = "MAP POLARITY VOTE", values = { false, true }, labels = ON_OFF,
    note = "Each texture votes whether its mortar is light or dark, and whether it is a tiled surface at all (signs keep a flat face)." },
  { section = "NEXT-GEN", id = "ngMapDenoise", label = "MAP DENOISE", values = { false, true }, labels = ON_OFF,
    note = "Original (compressed) textures are smoothed edge-aware before grooves are looked for, so block noise does not become bumps." },
  { section = "NEXT-GEN", id = "ngMapCache", label = "SURFACE MAP CACHE", values = { "off", "on", "clear" },
    labels = { off = "OFF", on = "ON", clear = "CLEAR NOW" },
    note = "Built surface maps are kept in the game's cache folder (gfxmaps/) and loaded on the next visit instead of rebuilt." },
  -- graphics round 7 (render/gfx/GfxLook7, GfxProbe7)
  { section = "NEXT-GEN", id = "ngLocalVote", label = "MAP LOCAL VOTE", values = { false, true }, labels = ON_OFF,
    note = "Mixed textures decide light or dark mortar area by area (bricks and cobbles in one atlas both keep their relief)." },
  { section = "NEXT-GEN", id = "ngAtlasKinds", label = "ATLAS KINDS", values = { false, true },
    labels = { [false] = "ONE PER PART (ROUND 6)", [true] = "PER TEXEL" },
    note = "Inside a texture that mixes materials, sandy texels with no grooves are treated as ground: rough, no glint, flatter." },
  { section = "NEXT-GEN", id = "ngReliefBoost", label = "RELIEF STRENGTH", values = { 1.0, 1.5, 2.0 },
    labels = { [1.0] = "ROUND 6", [1.5] = "STRONGER", [2.0] = "STRONGEST" },
    note = "Depth of the surface relief on stone, ground, wood and panels, and how strongly the light shows it." },
  { section = "NEXT-GEN", id = "ngStageDetail", label = "STAGE FLOOR DETAIL", values = { false, true }, labels = ON_OFF,
    note = "Battle stage floors get their own surface maps: wider, softer seams and more of the texture's fine detail." },
  { section = "NEXT-GEN", id = "ngWaterLook", label = "WATER SURFACE", values = { "off", "fresnel", "depth", "foam" },
    labels = { off = "ROUND 6", fresnel = "FRESNEL + GLINT", depth = "+ DEPTH TINT", foam = "+ EDGE FOAM" },
    note = "Stronger ripples, more opaque and reflective at grazing angles; colour and clarity from the depth under the water (screen-space depth difference); foam where it is shallow." },
  { section = "NEXT-GEN", id = "ngProbe", label = "ROOM PROBE REFLECTIONS", values = { "off", "low", "high" },
    labels = { off = "OFF", low = "LOW (64)", high = "HIGH (128)" },
    note = "A small cube map of the room (the game's own picture, no people) reflected by metal, glass, water and glossy floors. Not ray tracing." },
  -- graphics round 8 (GfxLook7 GAME COLOURS, render/gfx/GfxProbe8)
  { section = "NEXT-GEN", id = "ngLookBalance", label = "LOOK BALANCE", values = { "r7", "game" },
    labels = { r7 = "ROUND 7", game = "GAME COLOURS" },
    note = "GAME COLOURS: water and reflecting surfaces keep the game's own colours; reflections are lit like the surface (room light, alarm lights); shallow water is never clearer than the game drew it." },
  { section = "NEXT-GEN", id = "ngPaintGuard", label = "MAP PAINT GUARD", values = { false, true }, labels = ON_OFF,
    note = "Saturated painted marks (logos, signs) stay flat in the run-time surface maps: no parallax smear, no white outline." },
  { section = "NEXT-GEN", id = "ngPreviewNg", label = "MENU 3D PICTURES", values = { false, true },
    labels = { [false] = "GAME LIGHT", [true] = "NEXT-GEN LIGHT" },
    note = "The summary / storage POKeMON and the P*DA get per-pixel light, highlights and fine normal detail." },
  -- pbr round 1 (render/gfx/GfxPbr1)
  { section = "NEXT-GEN", id = "ngPbr", label = "SURFACE RELIEF MODEL", values = { "r9", "pbr" },
    labels = { r9 = "ROUND 9 (GROOVE LINES)", pbr = "DEPTH + PER-PIXEL LIGHT" },
    note = "DEPTH + PER-PIXEL LIGHT: bricks, stone and paving get bevelled faces and grain, lit per pixel by the sun and the room's lamps (highlights too), surface AO only in the shadowed light. ROUND 9: thin groove lines only." },
  { section = "NEXT-GEN", id = "ngSurfDebug", label = "SURFACE DEBUG VIEW", values = { "off", "normal", "height", "ao", "rough", "maps", "parallax", "shadow", "relief", "slope", "frame", "class", "vote", "depth", "atlas", "probe", "water", "albedo", "wnormal", "ndotl", "spec", "flags", "kbase", "kfinal" }, -- pbr1: the last seven
    labels = { off = "OFF", normal = "NORMALS", height = "HEIGHT", ao = "MATERIAL AO", rough = "ROUGHNESS", maps = "MAPS BOUND (R ENH, G SURF)",
      parallax = "PARALLAX OFFSET", shadow = "SELF-SHADOW", relief = "RELIEF", slope = "SLOPE", frame = "FRAME SIGN",
      class = "MATERIAL KIND", vote = "MAP VOTE (R LIGHT, B DARK, G TILED)", depth = "PARALLAX DEPTH",
      atlas = "ATLAS KIND (YELLOW = GROUND)", probe = "ROOM PROBE", water = "WATER DEPTH (RED = NONE)",
      albedo = "ALBEDO ONLY", wnormal = "WORLD NORMALS", ndotl = "N.L (RELIEF LIGHT)", spec = "HIGHLIGHTS ONLY", flags = "DRAW FLAGS (R CHARACTER, G LIT, B ROOM-LIT)",
      kbase = "RE-LIGHT FACTOR (0.5 = GAME)", kfinal = "FINAL / GAME COLOUR (0.5 = SAME)" },
    note = "For checking the maps: replaces the picture with one buffer." },
}

S.BY_ID = {}
for i, e in ipairs(S.SCHEMA) do e.order = i; S.BY_ID[e.id] = e end

S.PRESETS = {
  -- phone: the round-36 phone path (75% scale, half-size textures) minus a bit
  low = { resolution = 720, renderScale = 0.75, upscale = "bilinear", fpsCap = 60, -- droid60: was 30 (USER 2026-12-29: 60 frames on Android with next-gen on)
    texQuality = "half", filter = "bilinear", anisotropy = 1, mipmaps = true,
    msaa = 0, shadows = "off", shadowRes = 512, cascades = 1, drawDistance = 0.6, lod = 300, particles = 0.5,
    roomLights = true, fog = true, lightAnim = true, previewAa = 0,
    bloom = false, tonemap = "off", grade = false, fxaa = false, sharpen = 0 },
  -- the round-36 desktop look plus cheap extras (MSAA 2x, blob shadows)
  medium = { resolution = 0, renderScale = 1.0, upscale = "bilinear", fpsCap = 60,
    texQuality = "full", filter = "trilinear", anisotropy = 4, mipmaps = true,
    msaa = 2, shadows = "blob", shadowRes = 1024, cascades = 1, drawDistance = 1.0, lod = 600, particles = 1.0,
    roomLights = true, fog = true, lightAnim = true, previewAa = 4,
    bloom = false, tonemap = "off", grade = false, fxaa = false, sharpen = 0 },
  high = { resolution = 0, renderScale = 1.0, upscale = "sharpen", fpsCap = 60,
    texQuality = "full", filter = "trilinear", anisotropy = 16, mipmaps = true,
    msaa = 4, shadows = "map", shadowRes = 2048, cascades = 2, drawDistance = 1.0, lod = 0, particles = 1.0,
    roomLights = true, fog = true, lightAnim = true, previewAa = 8,
    bloom = true, tonemap = "neutral", grade = true, fxaa = false, sharpen = 0.25 },
}

S.PERSONAL_DEFAULTS = { vsync = "on", uiScale = 1.0, perf = "off", fov = 45,
  nextgen = true, ngLighting = true, ngNormals = true, ngSpecular = true, ngShadows = "all", -- ngdefault1: NEXT-GEN MODE ships ON (USER 2026-12-27), phones too (S.PHONE_NG)
  ngSsao = "high", ngSsr = "high", ngDof = true, ngExposure = 1.0, ngAa = "taa", ngParticles = true, ngAmbient = true,
  -- graphics round 3
  matColours = "game", ptBlend = "game",
  ngRoomSpec = true, ngPcss = true, ngSpotShadows = true, ngMotion = true, ngCharShade = false,
  -- graphics round 4
  ngHighlights = "physical", ngClipGuard = true, ngTexMaps = true,
  -- graphics round 5
  ngSurfMaps = "runtime", ngParallax = "shadow", ngSurfDepth = 1.0, ngPomSteps = 12, ngRelief = true, ngAoMix = "min",
  ngSurfDebug = "off",
  -- graphics round 6
  ngMaterials = true, ngWater = "ssr", ngCharDetail = "sheen", ngReliefLight = "sun", ngPomDepth = true,
  ngMapVote = true, ngMapDenoise = true, ngMapCache = "on",
  -- graphics round 7
  ngLocalVote = true, ngAtlasKinds = true, ngReliefBoost = 1.5, ngStageDetail = true, ngWaterLook = "foam", ngProbe = "high",
  ngPreviewNg = true,
  -- graphics round 8
  ngLookBalance = "game", ngPaintGuard = true, shaderWarm = true,
  -- graphics round 9
  roomShadows = "game", ngStyle = "remaster", bloomMode = "game",
  -- graphics round 10
  tevColours = "game", hudLayout = "wide", areaMood = "game", crispUi = "auto",
  -- graphics round 11
  tobjLayers = "game",
  -- pbr round 1
  ngPbr = "pbr" }

-- graphics round 9: NEXT-GEN STYLE = REMASTER. Next-gen rows the user has not
-- changed (still at PERSONAL_DEFAULTS) take these values, tuned against Dolphin
-- captures of the real game (docs/colosseum/GRAPHICS.md "Remaster"): the game's
-- floors are flat-lit and pale (Phenac Stadium floor 236,229,203 in the real
-- game, 237,229,203 in GAME COLOURS), so the relief, parallax self-shadow and
-- AO that darkened them are gentler; people and POKeMON get the rim light.
S.REMASTER = {
  ngReliefBoost = 1.0, ngSurfDepth = 0.5, ngParallax = "parallax", ngSsao = "low",
  ngProbe = "low", ngCharShade = true, ngStageDetail = false,
}
S.PERSONAL_DEFAULTS.autoScale = "auto" -- droid60: AUTO RENDER SCALE (phones / the Switch only)
S.PERSONAL_DEFAULTS.heatShimmer = true -- weather2: the HEAT SHIMMER row (on)

-- pbr round 1: with SURFACE RELIEF MODEL = DEPTH + PER-PIXEL LIGHT (GfxPbr1 sets the depth per material
-- kind and keeps the game's mean colour) REMASTER leaves SURFACE DEPTH as the row says; ROUND 9 keeps it
S.REMASTER_PBR_KEEP = { ngSurfDepth = true }

function S.isPhone(os_)
  return os_ == "Android" or os_ == "iOS"
end

-- the preset a player without a saved file starts on
function S.defaultPreset(os_)
  -- tex r7: the Switch (love-nx, "NX") starts on LOW too: a Tegra X1 under a homebrew heap (GfxCaps7.DEFAULTS)
  return (S.isPhone(os_) or os_ == "NX") and "low" or "medium"
end

-- ngdefault1 (USER 2026-12-27: "Ship the game with next gen on even for phones we want the bump maps and light beams
-- on even on phones"): NEXT-GEN MODE is on for every platform. Phones and the Switch keep EVERY next-gen effect
-- (per-pixel lighting, surface detail / parallax bumps, specular, room-light highlights, spot lights, soft shadows,
-- SSAO, reflections, water, particles) at cheaper settings of the same effect - never off. The LOW preset still sets
-- the render size (720p cap x 75%), so the next-gen buffers are that size too.
S.PHONE_NG = { ngSsao = "low", ngSsr = "low", ngAa = "fxaa", ngPomSteps = 8, ngProbe = "low", ngParallax = "parallax",
  ngShadows = "characters", ngPcss = false, ngMotion = false, ngWaterLook = "fresnel" }
function S.isLowPlatform(os_) return S.isPhone(os_) or os_ == "NX" end
-- lowmem1: a phone / tablet with 4 GB or less (src/core/LowMem) starts with NEXT-GEN MODE off, asked for by the user for
-- exactly such a tablet. A file from before moves to OFF once (d.light4 marks it): turned on again there, it stays on.
function S.isLight(os_)
  local ok, v = pcall(function() return S.isPhone(os_) and require("src.core.LowMem").small() end)
  return ok and v == true
end
-- the personal defaults for a platform (desktop: PERSONAL_DEFAULTS; phones / the Switch: + PHONE_NG)
function S.personalDefaults(os_)
  if not S.isLowPlatform(os_) then return S.PERSONAL_DEFAULTS end
  local t = {}
  for k, v in pairs(S.PERSONAL_DEFAULTS) do t[k] = v end
  for k, v in pairs(S.PHONE_NG) do t[k] = v end
  if S.isLight(os_) then t.nextgen = false end -- lowmem1
  return t
end

-- ngdefault1: a settings file written before version 2 moves to NEXT-GEN ON once. Version-1 files saved every row
-- (S.encode writes them all), so a NEXT-GEN MODE = OFF left at the old default cannot be told apart from one the
-- player turned off: both move to ON; the next save writes version 2, so turning it off again sticks. On phones / the
-- Switch, next-gen rows still at the OLD desktop default take the cheaper phone values. d = the normalized doc.
function S.migrate(doc, d, os_)
  if type(doc) ~= "table" or (tonumber(doc.version) or 1) >= 2 then return d, false end
  d.nextgen = true
  if S.isLowPlatform(os_) then
    for k, v in pairs(S.PHONE_NG) do
      if doc[k] == nil or doc[k] == S.PERSONAL_DEFAULTS[k] then d[k] = v end
    end
  end
  d.version = S.VERSION
  return d, true
end

local function valid(e, v)
  for _, x in ipairs(e.values) do if x == v then return true end end
  return false
end
S.valid = valid

-- a fresh document
function S.defaults(os_)
  local d = { version = S.VERSION, preset = S.defaultPreset(os_), custom = {} }
  for k, v in pairs(S.personalDefaults(os_)) do d[k] = v end -- ngdefault1: phones / the Switch: PHONE_NG
  for k, v in pairs(S.PRESETS[d.preset]) do d.custom[k] = v end
  if S.isLight(os_) then d.light4 = true end -- lowmem1
  return d
end

-- clean a loaded document (unknown keys dropped, bad values reset)
function S.normalize(doc, os_)
  local d = S.defaults(os_)
  if type(doc) ~= "table" then return d end
  if valid(S.BY_ID.preset, doc.preset) then d.preset = doc.preset end
  for k, _ in pairs(S.PERSONAL_DEFAULTS) do
    local e = S.BY_ID[k]
    if e and doc[k] ~= nil and valid(e, doc[k]) then d[k] = doc[k] end
  end
  local base = S.PRESETS[d.preset] or S.PRESETS[S.defaultPreset(os_)]
  for k, v in pairs(base) do d.custom[k] = v end
  if type(doc.custom) == "table" then
    for k, v in pairs(doc.custom) do
      local e = S.BY_ID[k]
      if e and e.preset and valid(e, v) then d.custom[k] = v end
    end
  end
  S.migrate(doc, d, os_) -- ngdefault1
  if d.light4 and doc.light4 ~= true then d.nextgen = false end -- lowmem1: once
  return d
end

-- the values the renderer reads (a flat table: every schema id but preset)
function S.effective(doc, os_)
  doc = doc or S.defaults(os_)
  local pd = S.personalDefaults(os_) -- ngdefault1
  local out = {}
  local p = doc.preset ~= "custom" and S.PRESETS[doc.preset] or nil
  for _, e in ipairs(S.SCHEMA) do
    if e.id ~= "preset" then
      if e.preset then
        local v
        if p then v = p[e.id] else v = doc.custom and doc.custom[e.id] end
        if v == nil then v = S.PRESETS.medium[e.id] end
        out[e.id] = v
      else
        local v = doc[e.id]
        if v == nil then v = pd[e.id] end -- ngdefault1: the platform's defaults
        out[e.id] = v
      end
    end
  end
  out.preset = doc.preset
  -- NEXT-GEN sits on top of the preset: it needs the depth texture, which an
  -- MSAA target cannot give here, so FXAA replaces MSAA; tone mapping is on
  -- (the HDR target needs one). Each effect keeps its own switch.
  if out.nextgen and out.ngStyle == "remaster" then
    for k, v in pairs(S.REMASTER) do
      if (doc[k] == nil or doc[k] == pd[k]) and not (S.REMASTER_PBR_KEEP[k] and out.ngPbr ~= "r9") then out[k] = v end -- pbr1: the new relief model keeps SURFACE DEPTH (GfxPbr1 sets depth per kind)
    end
  end
  if out.nextgen then
    out.msaa = 0
    out.fxaa = out.ngAa ~= "taa" -- TAA replaces FXAA (graphics round 2)
    if out.tonemap == "off" then out.tonemap = "neutral" end
    if out.ngShadows ~= "off" then out.shadows = "map" end
  end
  return out
end

-- set one value; returns the doc. A preset row changed by hand turns the
-- preset into CUSTOM (starting from the old preset's values).
function S.set(doc, id, v)
  local e = S.BY_ID[id]
  if not e or not valid(e, v) then return doc, false end
  if id == "preset" then
    doc.preset = v
    if v ~= "custom" then
      doc.custom = doc.custom or {}
      for k, x in pairs(S.PRESETS[v]) do doc.custom[k] = x end
    end
    return doc, true
  end
  if e.preset then
    if doc.preset ~= "custom" then
      doc.custom = doc.custom or {}
      for k, x in pairs(S.PRESETS[doc.preset] or {}) do doc.custom[k] = x end
      doc.preset = "custom"
    end
    doc.custom[id] = v
  else
    doc[id] = v
  end
  return doc, true
end

-- the current value of a row (as the effective table has it, before the
-- next-gen overrides, so a row shows what the player chose)
function S.get(doc, id)
  if id == "preset" then return doc.preset end
  local e = S.BY_ID[id]
  if not e then return nil end
  if e.preset then
    local p = doc.preset ~= "custom" and S.PRESETS[doc.preset]
    if p then return p[id] end
    return doc.custom and doc.custom[id]
  end
  local v = doc[id]
  if v == nil then v = S.PERSONAL_DEFAULTS[id] end
  return v
end

-- step a row through its values (dir +1 / -1, wraps)
function S.step(doc, id, dir)
  local e = S.BY_ID[id]
  if not e then return doc end
  local cur = S.get(doc, id)
  local at = 1
  for i, x in ipairs(e.values) do if x == cur then at = i; break end end
  at = ((at - 1 + (dir or 1)) % #e.values) + 1
  return (S.set(doc, id, e.values[at]))
end

function S.label(id, v)
  local e = S.BY_ID[id]
  if e and e.labels and e.labels[v] ~= nil then return e.labels[v] end
  if type(v) == "number" and v > 0 and v <= 2 and (id == "renderScale" or id == "particles" or id == "drawDistance"
      or id == "uiScale" or id == "ngExposure" or id == "ngSurfDepth") then
    return ("%d%%"):format(math.floor(v * 100 + 0.5))
  end
  return tostring(v):upper()
end

-- the 3D target size for a view of vw x vh pixels (render scale, then the
-- 3D RESOLUTION height cap)
function S.renderSize(eff, vw, vh)
  local s = eff.renderScale or 1
  if (eff.resolution or 0) > 0 then
    s = s * math.min(1, eff.resolution / math.max(1, vh))
  end
  s = math.max(0.25, math.min(2, s))
  return math.max(16, math.floor(vw * s)), math.max(16, math.floor(vh * s)), s
end

-- ---- serialising (a plain table of scalars, read back with load in an empty env) ----
local function ser(v)
  if type(v) == "string" then return ("%q"):format(v) end
  return tostring(v)
end

function S.encode(doc)
  local out = { "return {" }
  local keys = {}
  for k in pairs(doc) do if k ~= "custom" then keys[#keys + 1] = k end end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local v = doc[k]
    if type(v) ~= "table" then out[#out + 1] = ("  %s = %s,"):format(k, ser(v)) end
  end
  out[#out + 1] = "  custom = {"
  local ck = {}
  for k in pairs(doc.custom or {}) do ck[#ck + 1] = k end
  table.sort(ck)
  for _, k in ipairs(ck) do out[#out + 1] = ("    %s = %s,"):format(k, ser(doc.custom[k])) end
  out[#out + 1] = "  },"
  out[#out + 1] = "}"
  return table.concat(out, "\n") .. "\n"
end

function S.decode(text)
  if type(text) ~= "string" then return nil end
  local fn = (loadstring or load)(text, "=colosseum_gfx", "t", {})
  if not fn then return nil end
  if setfenv then setfenv(fn, {}) end
  local ok, t = pcall(fn)
  return ok and type(t) == "table" and t or nil
end

-- ---- the live document (love.filesystem; fs injectable for tests) ----
local current
S.listeners = {}

local function osName()
  local ok, n = pcall(function() return love.system.getOS() end)
  return ok and n or "Windows"
end

function S.fs() return love and love.filesystem end

function S.load(force)
  if current and not force then return current end
  local doc
  local f = S.fs()
  if f and f.getInfo and f.getInfo(S.PATH) then
    local ok, text = pcall(f.read, S.PATH)
    if ok then doc = S.decode(text) end
  end
  current = S.normalize(doc, osName())
  return current
end

function S.save()
  local f = S.fs()
  if not (f and f.write and current) then return false end
  return (pcall(f.write, S.PATH, S.encode(current)))
end

-- optreset1: every graphics setting back to this device's defaults (the same table: callers hold it)
function S.resetAll()
  local doc = S.load()
  for k in pairs(doc) do doc[k] = nil end
  for k, v in pairs(S.normalize(nil, osName())) do doc[k] = v end
  return doc
end

function S.doc() return S.load() end
function S.eff() return S.effective(S.load(), osName()) end

-- change a value, save, tell the renderer
function S.change(id, v)
  local doc = S.load()
  local _, ok = S.set(doc, id, v)
  if ok then S.save(); S.notify(id) end
  return ok
end

function S.stepAndSave(id, dir)
  S.step(S.load(), id, dir)
  S.save()
  S.notify(id)
end

function S.notify(id)
  for _, fn in ipairs(S.listeners) do pcall(fn, id) end
end

function S.onChange(fn) S.listeners[#S.listeners + 1] = fn end

-- tests
function S._reset(doc) current = doc; S.listeners = {} end

return S
