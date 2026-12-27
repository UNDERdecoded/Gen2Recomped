-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD ROUND 36 (XD-CHAMBER, -- xd36c): THE PURIFY CHAMBER'S OWN SCREEN, drawn from the player's disc (no game
-- data here: every model, camera, window, picture part and line comes from the cache at run time).
--
-- READ (docs/xd/FORMATS.md "Round 36 (XD-CHAMBER)"; the Dolphin reference: kit scratch_claude/xd/chamber1):
--   * the HOLOGRAM: hologram_menu_d's r_hole_rl (the round stage: four ring pads at radius 45 - joints 38 .. 41 - and the
--     raised middle), seen through its own cameras: cam_r_hole_rl_loop (the overview), cam_r_hole_rl_start (20 frames:
--     from straight above down to the overview - the way in), cam_r_hole_rl_rl_start (240 frames: up and into the tunnel -
--     the ceremony's way in) and cam_r_hole_rl_rl_loop (fov 25: the close look at a pad). The stage's own clips play.
--   * the EDIT screen ("SET ARRANGEMENT"): relivehall_menu's relive_csr seen through cam_relive_csr (the blue circuit
--     backdrop with the black hole), start.dol's window 0x67 (its picture parts: relivehall_menu's uv_rlv_bg_01 / num_00 /
--     csr_00 / catch_cursor), the nine SETS' strip 0x72 (the digits, each SET's TEMPO / heart bars) and the SET box 0x71
--     (moved over the chosen SET's digit), the PC through the PC box screen's own windows (Xd27Pc).
--   * the words: relivehall_menu's table (53519 ..; EDIT / SWITCH / CANCEL 53556 .., "What shall I do with this" 53520,
--     MOVE / SUMMARY / CANCEL, the questions 53595 / 53596, 53597 / 53598, SET ARRANGEMENT 53601, BACK 53594 ...).
--   * the song stm_bgm_relivehall while the screen is up.
-- xd36c3: the hologram module's setup / ceremony ARE read now (start.dol 0x80088608 / 0x80087EEC: the stage variant, the
-- ambient event, the links' colours, Michael, the ceremony's waits - see M.VARIANTS below); still RECONSTRUCTED: which
-- pad a member stands on (the Shadow POKeMON on the far pad, the ring on the others in order), the command window's
-- frame (window 0x35's nine-slice grown to three rows), the edit screen's node circle and cursor, the hologram look of
-- the ring (a pale additive pass), the Shadow POKeMON's aura (a violet pass), the SWITCH row (to the next SET in use).
-- xd36c7: the ring's look (render layer 2 added over the stage) and the members' size are READ now (M.LAYER2, M.SIZE).
-- The rule (TEMPO, steps, purification) stays Xd20Chamber's (XD-STORY's); this module only shows / drives it.

local M = { ON = true }
M.ARCH = { holo = "hologram_menu_d", csr = "relivehall_menu" }
M.MODEL = { holo = "r_hole_rl", csr = "relive_csr" }
M.CAM = { holo = "cam_r_hole_rl_loop", inn = "cam_r_hole_rl_start", dive = "cam_r_hole_rl_rl_start", close = "cam_r_hole_rl_rl_loop", csr = "cam_relive_csr" }
M.WIN = { edit = 0x67, box = 0x71, strip = 0x72, frame = 0x35 }
M.TXT = { edit = 53556, switch = 53557, cancel = 53558, what = 53520, move = 53526, summary = 53523, cancel2 = 53524, rotate = 53522, place = 53525,
  holding = 53531, set = 53533, tempo = 53534, purify = 53535, flow = 53536, pc = 53539, contEdit = 53595, contView = 53596,
  ring = 53597, toPc = 53598, arrange = 53601, setN = 53591, lv = 53592, back = 53594, ready = 53553 }
M.SONG = "stm_bgm_relivehall"
M.SHADOW_PAD = 0                 -- the Shadow POKeMON stands on the group's middle (y 40; Dolphin: above the ring's centre)
M.STAGE_CLIP = 3                 -- the stage's 119-frame loop (xd36c8: kept for M.GROUP_CLIP = false)
-- xd36c8: THE STAGE'S CLIP BY THE RING'S COUNT. The stages' clips end in one set of three per pad group (rest 0 frames,
-- start 98, loop 100): r_hole_B 15 clips = 3 common + 4 sets, r_hole_rl 17 = 5 + 4, r_hole_A / C 6 = 3 + 1. Dolphin RAM (kit
-- chamber1 states cc1, r_hole_B, ring 4) has the group's middle joints at local scale 1.5 / 0.44 / 0.27 / 10 - only the n = 4
-- set's clips (14 / 15) pose them so (the common clip 3: 1.0). So the game plays the count's own loop: clip #clips - 3 (4 - n).
-- With clip 3 the link arcs (the group's 64 x 64 additive quads) stood at the pads as tall white glows (port only).
M.GROUP_CLIP = true
function M.groupClip(stage, n)
  local k = stage and stage.m and stage.m.anims and #stage.m.anims.clips or 0
  if not M.GROUP_CLIP or k < 6 then return M.STAGE_CLIP end
  local sets = (k == 15 or k == 17) and 4 or 1
  local c = k - 3 * (sets - math.max(1, math.min(sets, n or 1)))
  return c
end
-- RECONSTRUCTED (fitted to Dolphin's overview, kit chamber1 tools/fitcam.py: four pads + the middle, 8 px rms): the
-- overview's camera - eye (0, 41.8, 125) on the stage's middle, fov 45 (cam_r_hole_rl_loop's (0, 93.3, 140.7) frames the
-- ring 1.3 x smaller and 15 degrees higher than the game shows); every POKeMON stands MON_H units tall
M.OVERVIEW = { 0, 57.26, 141.69, 0, 5.077, -0.142, 45 } -- xd36c10: READ from Dolphin RAM (kit chamber1 states cc1 / efb1, r_hole_B): the live CObj (eye WObj 0x807E4DE0, interest 0x807E4E20, fov 45, aspect 1.18) and its view matrix (+0x90: rows (1 0 0 0) (0 .938 -.345 -4.814) (0 .345 .938 -152.747) = eye (0, 57.22, 141.62)) - the path's END is the 4th CV, the file's rest eye; r4 .. r9 took the 5th (0, 40.52, 130.38) -- xd36c4: r_hole_A / B / C's loop camera READ: its eye rides a path (WObj track type 4, which
-- EventCamera does not decode; the loop holds it at 1.0) - the cardinal spline in cam_r_hole_B_loop (+0x190: type 3, 3 points,
-- tension 0.5, CVs at +0x120 .. +0x158) ends on its last CV (0, 40.52, 130.38) [ASSUMPTION: the last CV, not the third;
-- Dolphin agrees: r1's fit was (0, 41.8, 125)]; the interest (0, 5.077, -0.142). A / C carry the same rest values (their paths
-- not dumped). r_hole_rl's loop camera has no path: read as is. All with the CObj aspect M.ASPECT.
-- (EventCamera) frames the stage higher and farther than Dolphin; this fit (made against Dolphin's r_hole_B, heart 1000) stays for every variant
M.MON_H = 10.5
-- xd36c4: the chamber cameras' CObj aspect (+0x34 = 0x3F970A3D, read in cam_r_hole_B_loop): projected into the 4:3 screen, so the
-- picture is stretched across. The r1 fit (M.OVERVIEW) applies to r_hole_A / B / C only (it was fitted against r_hole_B).
M.ASPECT = 1.18
M.AURA_EVENT = "wzx_dark_pokemon" -- xd36c5: the Shadow POKeMON's aura (0x80089B64 -> 0x801D0298 event 0x25 = xd_r17 events -> wzx_dark_pokemon; 0x87 = wzx_hyper_pokemon)
M.AURA_REVERSE = "wzx_hyper_pokemon" -- xd36c6: event 0x87, a Shadow POKeMON in Reverse Mode (status 0x3E)
M.AURA_FALLBACK = false -- xd36c5: true brings back r2's by-eye violet pass
M.NATIVE, M.NATIVE_K = true, 1.8 -- RECONSTRUCTED K (by eye: Dolphin's EEVEE / MAREEP against Michael; the attach point's own scale is not read) -- xd36c3: the members at their own size x the pad joint's scale (code: 0x800F8110 flags 7)
M.PALE = { 0.85, 0.95, 0.9, 1 } -- RECONSTRUCTED: the hologram's washed-out look of the ring (an additive pass; Dolphin) -- xd36c7: retired by M.LAYER2 (kept for M.LAYER2 = false)
-- xd36c7: THE MEMBERS' SIZE FROM CODE (0x80089918, called for every member after the attach): scale = 0x8001EDF4(h, species)
-- x u16 [[r13 - 0x75AC] + 4] (100 in RAM) / 100.0 -> 0x801D1DAC (s, s, s). 0x8001EDF4 = G x K / (SP[species] x max(ext.x,
-- ext.y) / CLS[size class]) with ext = the model's bound box at its current frame (0x801A120C -> 0x801A14E8: the per-frame
-- table, max - min), the size class = handler +0x50 (0x801D2240; the .pkx header +0x14), CLS at r2 - 0x7DA8, K = 11.0
-- (r2 - 0x7D90), G = [r13 - 0x56C8] (2.0, set once from r2 - 0x7D8C), SP = 0x80234578's switch (1.0 for the rest). Checked
-- against Dolphin's RAM (kit chamber1 states cc1: the member objects' +0x30 scale): TEDDIURSA 2.808, EEVEE 3.279, MAREEP
-- 2.432, WOOPER 3.174; this with the port's bind-pose bounds: 2.764, 3.280, 2.430, 3.211 (the game's box is per frame).
M.SIZE = { K = 11, G = 2, CLS = { [-2] = 0.6, [-1] = 0.75, [0] = 1, [1] = 1.15, [2] = 1.25, [3] = 1.4 },
  SP = { [6] = 0.7, [26] = 0.7, [38] = 0.6, [68] = 0.78, [74] = 0.8, [75] = 0.8, [87] = 1.2, [92] = 0.8, [101] = 1.2, [108] = 1.3,
    [130] = 1.1, [133] = 0.8, [142] = 0.85, [144] = 0.6, [145] = 0.75, [146] = 0.6, [217] = 0.75, [226] = 0.75, [249] = 0.85,
    [250] = 0.65, [300] = 0.7, [309] = 0.75, [310] = 0.75, [314] = 1.18, [331] = 0.78, [332] = 1.2, [342] = 1.25, [348] = 1.2,
    [363] = 0.8, [404] = 0.7, [407] = 0.65, [408] = 0.65 } }
-- xd36c7: the Shadow POKeMON's lift (0x800899D4, the middle member only): 0x801D1E8C(h, (0, dy, 0)) by species (0 otherwise).
-- ASSUMPTION: applied as a world offset (the handler's offset and its scale's order not read).
M.SHADOW_DY = { [12] = -8, [15] = -5.5, [21] = -2, [22] = -9, [49] = -9, [70] = -2, [71] = -6.5, [131] = -6.5, [165] = -2,
  [166] = -10, [330] = -6.5, [331] = -20, [349] = -6.5 }
-- (pure) a member's scale: size class cls, species sp, its model's bounds (nil when the bounds are missing)
function M.memberScale(cls, sp, bmin, bmax)
  if not (bmin and bmax) then return nil end
  local e = math.max(math.abs(bmax[1] - bmin[1]), math.abs(bmax[2] - bmin[2]))
  if e <= 1e-6 then return nil end
  local c = M.SIZE.CLS[cls or 0] or 1
  return M.SIZE.G * M.SIZE.K / ((M.SIZE.SP[sp] or 1) * e / c)
end
-- xd36c7: THE HOLOGRAM LOOK FROM CODE (the render layer, 0x80089670 / 0x8008902C; FORMATS "Round 36 r7"): the members are on
-- render layer 2 ONLY (their objects' layer bytes +0x64 = 02 FF ..; the stage 00, Michael 00 + 09: Dolphin RAM, cc1).
-- The setup moves layer 2 before layer 0 (0x802B7B98(2, 0, 1): drawn first), points it at a screen-size texture
-- (0x802A9F58: layer +0x19A4, flag 0x200) and sets its clear flags colour / alpha / depth (0x802AA0E4(1, 1, 1)): the members
-- are drawn alone, copied to the texture and the buffer cleared (0x802A8D28 -> 0x802B8560). Layer 6 (0x8008902C) then draws
-- the texture over the whole screen (640 x 480 ortho quad): TEV colour = TEXC, alpha = TEXA x RASA (RASA = the byte at
-- [r13 - 0x75AC], 0xFF), blend (BLEND, SRCALPHA, ONE) = ADDITIVE, z compare off, colour update on, alpha off. So the members
-- add onto the stage (no depth against it, their own depth among themselves): the glow is that, not a tint.
M.LAYER2 = true
-- xdch23: THE WHOLE LAYER ORDER, READ (start.dol + Dolphin RAM, kit xd/ch23 tools/layers23.py on chamber1's c1.sav): the layer
-- list (head r13-0x4178, flushed in list order by 0x802A8714 -> 0x802A8D28 per layer) is 9, 2, 0, 8, 4, 6, 7.
--   9 = "model z layer" (0x802B7CD0 from 0x80089670, inserted BEFORE layer 2; flags 0x18 = clear colour + alpha after, NOT
--       depth; no copy). Its only object is Michael (his layer bytes 00 09: object 0x378 made at 0x80088E10, 0x800F7664(obj, 2,
--       {0, layer 9})). So Michael's DEPTH is in the buffer when layer 2 draws.
--   2 = the members + their particles, depth-tested against Michael, copied to the RGBA8 texture (flag 0x200, mode 0), then
--       colour + alpha + depth cleared (flags 0x38).
--   0 = the stage + Michael (normal draw; fresh depth). 8 / 4 = the other scene layers.
--   6 = 0x8008902C: the texture over the screen, TEV rgb = TEXC, a = TEXA x RASA, blend (BLEND, SRCALPHA, ONE), z off.
-- Effect: a member (or a particle) BEHIND Michael is hidden in the layer - it does not shine through him. The port's layer
-- started with an empty depth (r7..r22), so the back member's glow was added over Michael. XD36ZLAYER=0 = before.
M.ZLAYER23 = not (os.getenv and os.getenv("XD36ZLAYER") == "0")
-- xdch24: THE RING MEMBERS' FACING, READ (Dolphin RAM, kit xd/ch24 tools/memb24.py + jobj24.py on chamber1's c1 / c416 / c446):
-- the module 0x807E76E0 keeps its character objects at +0x3A4 / +0x3B0 / +0x3BC (the members, layer bytes 02) and each
-- member's JObj (+0xC, no parent) has rotation Y = -1.5708 on the pad at (0, 0, +45) and +1.5708 on the pad at (0, 0, -45),
-- the same in the overview and through the ceremony: exactly the yaw of the stage's attach joints (port j147 -90, j148 +90;
-- the attach copies the joint's rotation, 0x800F8110 flags 7). The port turned every ring member to face the middle (r2,
-- by eye), so in the ceremony's fixed view (+316 .. +476) EEVEE showed its back and the member behind the middle column its
-- lit front (bright) where Dolphin shows both side-on (EEVEE facing left, the back one in profile, dim / greyish).
-- XD36JOINTYAW=0 = before. The Shadow POKeMON keeps its rule (pad 1 = its joint's yaw 0 on the ready stage).
M.JOINT_YAW24 = not (os.getenv and os.getenv("XD36JOINTYAW") == "0")
-- xd36c10: THE HOLOGRAM'S LIGHTS FROM CODE. The setup loads the stage file's own scene_data light sets (file id | 0x400 =
-- the stage DAT 0x18D9 / 0x18DC / 0x18DF / 0x18E4, 0x80089768 -> 0x80243e38(data, "scene_data") +8; 0x80088D7C's loop keeps
-- each LObj at module +0x348, count +0x368). The port's cache has no lights for the hologram archives, so the members were
-- drawn unlit (texture x material diffuse 0.7: flat, solid). Dolphin RAM (kit chamber1 states cc1, r_hole_B, module
-- 0x807E76E0): 4 LObjs - ambient 0xB3B3B3; infinite (flags 0x0D) white from (1, -20, 1) (from BELOW); infinite 0x32B68A
-- (teal) from (-0.12, 29, -14.12); point 0x808080 at (11.8, 19.547, 24.139), ref_br 0.99, ref_dist 4.72, GX_DA_STEEP.
-- The members' materials (RAM): ambient 0x80, diffuse 0xB3 (EEVEE 0xFF), render mode 0x3005 / 0x3015 (constant + diffuse
-- lit). Drawn as GX's channel: material colour x clamp(ambient register + sum(light x att x N.L)), the ambient register =
-- material ambient x the ambient LObj (CmdlMesh's texel x diffuse x min(li, 1) is that form). r_hole_A / C / rl assumed
-- to carry the same set (only B read).
-- CHECKED against the real layer (kit chamber1 states/efb1.sav: Dolphin with the movie's skipEFBCopyToRam byte 0x92 = 0, so
-- the layer's copy reaches RAM; out/c10_layer2_vs_frame.png): the copy is GX RGBA8 (0x80101A60 maps HSD 0x45 -> 6), its
-- alpha 255 everywhere (the members' colour simply ADDED), the members in it DIM and teal-lit (WOOPER 52/92/89, MAREEP's
-- wool 106/158/97, TEDDIURSA 124/127/76, EEVEE 68/43/27) - the pale, see-through look is the stage under them plus this.
-- The layer also holds the particles (the Shadow aura's flames, the notes, the motes): M.drawLayer2Extra.
M.HOLO_LIGHTS = { amb = { 0xB3 / 255, 0xB3 / 255, 0xB3 / 255 }, matAmb = 0x80 / 255,
  inf = { { 1, -20, 1, 1, 1, 1 }, { -0.12, 29, -14.116, 0x32 / 255, 0xB6 / 255, 0x8A / 255 } },
  pt = { 11.8, 19.547, 24.139, 0x80 / 255, 0x80 / 255, 0x80 / 255, br = 0.99, dist = 4.72 } }
-- xd36c11: r_hole_rl's own set READ (Dolphin RAM, kit chamber1 states/c1.sav: the ready SET, module sound 0x8E7): ambient
-- 0x000000; three POINT lights (flags 0x0E / 0x0E / 0x2E): white at (11.8, 24.51, 44.23) ref 0.99 / 4.72, 0xA88AB4 (lilac)
-- at (-0.57, 7.3, 71.66) 0.99 / 6.62, white at (7.77, 52.35, -9.12) 0.99 / 3.68 (STEEP assumed as B's). r_hole_A / C: no
-- Dolphin state with those stages yet - B's set used.
M.HOLO_LIGHTS_V = { [3] = { amb = { 0, 0, 0 }, matAmb = 0x80 / 255, inf = {},
  pts = { { 11.8, 24.51, 44.23, 1, 1, 1, br = 0.99, dist = 4.72 }, { -0.57, 7.3, 71.66, 0xA8 / 255, 0x8A / 255, 0xB4 / 255, br = 0.99, dist = 6.62 },
    { 7.77, 52.35, -9.12, 1, 1, 1, br = 0.99, dist = 3.68 } } } }
-- (pure) GX_DA_STEEP's distance attenuation (GXInitLightDistAttn: k0 1, k1 0, k2 (1 - br) / (br d^2)) at distance d
function M.steepAtt(br, dist, d)
  local k2 = (1 - br) / (br * dist * dist)
  return 1 / (1 + k2 * d * d)
end
-- (pure) CmdlMesh opts.lights for a member at (x, y, z) (dif: an optional colour folded into the lights; nil = 1)
function M.litFor(L, x, y, z, dif)
  L = L or M.HOLO_LIGHTS
  local d = dif or { 1, 1, 1 }
  local inf = {}
  local function add(dx, dy, dz, r, g, b)
    local n = math.sqrt(dx * dx + dy * dy + dz * dz)
    if n > 1e-6 then inf[#inf + 1] = { dx / n, dy / n, dz / n, r * d[1], g * d[2], b * d[3] } end
  end
  for _, l in ipairs(L.inf or {}) do add(l[1], l[2], l[3], l[4], l[5], l[6]) end
  for _, p in ipairs(L.pts or { L.pt }) do -- xd36c11: every point light (r_hole_rl has three)
    if #inf < 3 then
      local dx, dy, dz = p[1] - x, p[2] - y, p[3] - z
      local k = M.steepAtt(p.br, p.dist, math.sqrt(dx * dx + dy * dy + dz * dz))
      add(dx, dy, dz, p[4] * k, p[5] * k, p[6] * k)
    end
  end
  local a, ma = L.amb, L.matAmb or 1
  return { amb = { a[1] * ma, a[2] * ma, a[3] * ma }, inf = inf, xd36c10 = true }
end
-- draw actor a lit by the hologram's lights (GX channel, see M.HOLO_LIGHTS; the point light seen from the member's middle)
function M.drawLit(a, vp, view, L)
  local lt = M.litFor(L, a.x or 0, (a.y or 0) + 5, a.z or 0)
  pcall(a.draw, a, vp, view, { flipY = -1, texMatrix = true, lights39 = lt })
  M.stats.lit = (M.stats.lit or 0) + 1
end
M.MID_Y = 20 -- xd36c4: the Shadow POKeMON's attach node (node 2n + 2) is at y 20 in every stage; r1 .. r3: 16.7, the column's top -- the middle column's top joint (each group's joint on the axis at y 16.7; Dolphin: the Shadow POKeMON's feet)
M.DIGIT_X = { 45, 111, 176, 241, 309, 375, 442, 507, 574 } -- window 0x72's digit elements (x)
M.BOX_DX = -41                   -- window 0x71's box against its digit (0x71's frame at 4 over digit 1 at 45)
M.FADE = 0.25
M.stats = { opened = 0, holo = 0, edit = 0, pick = 0, placed = 0, cer = 0, models = 0 }

local function C() return require("src.xd.Xd20Chamber") end
local function W() return require("src.xd.Xd21Win") end
local function H() return require("src.xd.Xd20Menu") end

-- ---- pure parts ---------------------------------------------------------------------------------------
-- (pure) the pad each member of a set stands on: { shadow = pad, ring = { pad, ... } } (pads 1..4 of M.PADS)
function M.padsOf(set)
  local out = { ring = {}, group = math.max(1, math.min(4, #(set and set.normals or {}))) }
  if set and set.shadow then out.shadow = "mid" end
  for i = 1, math.min(#(set and set.normals or {}), 4) do out.ring[i] = i end
  return out
end
-- (pure) the edit screen's node spots (640 x 480): the middle and n ring spots round it (n = members, + 1 free while
-- there is room), the first one at the top, clockwise (Dolphin: 2 members at the top and the bottom)
M.NODE_C = { 320, 278 }
M.NODE_R = 92
function M.nodes(n, hold)
  local t = { { x = M.NODE_C[1], y = M.NODE_C[2], mid = true } }
  local k = math.min(4, n + ((hold and n < 4) and 1 or 0))
  if k == 0 then k = 1 end
  for i = 1, k do
    local a = -math.pi / 2 + (i - 1) * 2 * math.pi / k
    t[#t + 1] = { x = M.NODE_C[1] + math.cos(a) * M.NODE_R, y = M.NODE_C[2] + math.sin(a) * M.NODE_R, ring = i }
  end
  return t
end
-- (pure) the heart bar's five cells lit by the gauge (XD's 5-cell gauge: Xd20Menu.heartLevel's cut)
function M.heartCells(m)
  if not (m and m.shadow and not m.purified) then return 0 end
  local mx = m.heartMax or 0
  if mx <= 0 then return 0 end
  return math.max(0, math.min(5, math.ceil(5 * (m.heart or 0) / mx)))
end
-- (pure) TEMPO as the wedge's fraction (the BEST CIRCLE fills it)
function M.tempoFrac(t) return math.max(0, math.min(1, (t or 0) / C().BEST)) end
-- (pure) is a set's Shadow POKeMON ready (heart open)?
function M.ready(set) return set and set.shadow and not set.shadow.purified and (set.shadow.heart or 0) <= 0 and true or false end

-- -- xd36c3: THE HOLOGRAM FROM CODE (start.dol 0x80088608, the hologram's setup; docs/xd/FORMATS.md "Round 36 r3"):
--   * WHICH STAGE: 0x8028D4E4(set) = 3 when the set's Shadow POKeMON is ready (0x8028D7F4), else the ring's sum S = BASE[n]
--     + the links (TEMPO before the facing multiplier): S = 0 -> 0, S = 0x60 -> 2, else 1. The setup switches on it:
--     0 = hologram_menu_a (r_hole_A, cam_r_hole_A_loop, sound row 0x8E4, event 0xF0 only with a Shadow POKeMON), 1 = _b
--     (0x8E5, event 0xF3), 2 = _c (0x8E6, 0xEF), 3 = _d (r_hole_rl, 0x8E7, 0xEF). The event (a battle sequence) is played
--     once, looped, at the stage's origin (0x801D2938 / 0x801D0298(h, event, 4, 0), position and turn 0).
--   * THE LINKS' LIGHT ARCS: the stage's colour slots (model + 0x5E0, 0x34 bytes each; 0x800EEEE0 = the slot's RGBA,
--     0x800EF090 flag 1) take 0x8008850C(a, b) = 0x8032E548[level] (level = 0x8028C5A8: the best of the 2 x 2 type pairs):
--     level 0 (x0 / x0.5) 0x2800FFFF, 1 (x1) 0x28AAFFFF, 2 (x2) 0xC8F0FFFF; no partner = 0x000000FF. The slot of each link
--     (tables 0x803C7C0C -> common_rel's byte +6): the Shadow POKeMON's link to the member it faces = slot n + 1, the ring
--     link from member i to i + 1 = slot n + 1 - pad(i) (pad(i) = the member's pad, after the facing byte).
--   * MICHAEL in the middle: rinto_0000 (file 0x16C9) on the stage, its clip 3 at half speed (0x800F399C / 0x800F33D0).
--   * the members: 0x80089B64 (the .pkx model, attached to a stage joint with flags 7: the joint's place, turn and SCALE),
--     a Shadow POKeMON in its Shadow mode (0x801D24AC(h, 0x80112338(mon)) -> 0x801D6FAC).
M.VARIANTS = {
  [0] = { arch = "hologram_menu_a", model = "r_hole_A", cam = "cam_r_hole_A_loop", event = "wzx_relive_01", needShadow = true },
  [1] = { arch = "hologram_menu_b", model = "r_hole_B", cam = "cam_r_hole_B_loop", event = "wzx_relive_02" },
  [2] = { arch = "hologram_menu_c", model = "r_hole_C", cam = "cam_r_hole_C_loop", event = "wzx_relive_03" },
  [3] = { arch = "hologram_menu_d", model = "r_hole_rl", cam = "cam_r_hole_rl_loop", event = "wzx_relive_03" },
}
M.LINK_RGBA = { [0] = { 0x28, 0x00, 0xFF, 0xFF }, { 0x28, 0xAA, 0xFF, 0xFF }, { 0xC8, 0xF0, 0xFF, 0xFF } }
M.LINK_NONE = { 0, 0, 0, 0xFF }
-- xd36c8: the group's link part (64 x 64 additive, grey 0x33, 6 (n + 1) corners) is, in the bind pose, one UPRIGHT 34 x 33
-- quad per pad (x / z +-17 round the pad, y -3 .. 30) and one over the middle (y 17 .. 50) - kit chamber1 r36amb, tag b5.
-- Drawn so (slot colours on them) they were the port-only white / blue glows on every member and the big blue glow behind
-- the Shadow POKeMON (Dolphin has none: kit chamber1 out/grid_b4.png). How the game places / sizes them (billboard joints,
-- the group's scale 10 / 4.0 joints in RAM, the slot colour as a multiplier of the 0x33 material) is NOT read: hidden
-- until it is. true brings back the r3 drawing.
M.LINK_QUADS = false
-- xd36c19: HOW THE GAME DRAWS THEM (Dolphin RAM, kit chamber1 states/cc1.sav, tools/dobj18.py / jflags18.py / cmpr18.py):
-- the part (material dif 333333, rendermode 0x60003011) is RIGID on one stage joint whose flags are 0x00080200 = JOBJ
-- BILLBOARD, at (0, 40, 0) world scale 4 = its bind pose (not animated). Its TObj (0x809975C0) has no AObj and an identity
-- texture matrix (scale 1, no translation / rotation): NO texture animation. The picture (64 x 64 CMPR at 0x80F76520,
-- out/c19_linkpic.png) is a soft round glow. So each quad is a camera-facing glow whose offset from the joint (bind
-- vertex - (0, 40, 0), already x 4) lies along the view's right / up / back axes: the middle quad = the whitish haze above
-- the middle, the pad quads = soft glows left / right / near / far of it. Colour = the slot colour x the material grey
-- (ASSUMPTION: a multiplier; quads in slot order as r3). OFF by default until the offsets read right: kit A/B with
-- XD36LINKBB=1 (c19c: LINK_RAW puts three separate glows along the top, Dolphin cc1 shows ONE broad haze top-middle).
M.LINK_BB = not (os.getenv and os.getenv("XD36LINKBB") == "0") -- xd36c20: ON with M.LINK_HSD (c20a: the broad whitish haze top-middle + soft white glows on the members as Dolphin cc1; out/c20a_sbs_links.jpg); XD36LINKBB=0 = off
M.LINK_C = { 0, 40, 0 }
M.LINK_K = 0x33 / 255
-- xd36c19: the offsets. The mesh's numbers (middle x +-17 y 17..50; pads round (+-45, 0) / (0, +-45) at y -3..30) read as
-- placed for a joint at the origin, scale 1; taken as view-space offsets from the joint (0, 40, 0) they put the middle glow
-- at the top centre = Dolphin cc1's whitish haze above the middle. false = offsets from (0, 40, 0) (glows round Michael).
-- RECONSTRUCTED (fitted by eye; the billboard's scale handling is not read).
M.LINK_RAW = not (os.getenv and os.getenv("XD36LINKRAW") == "0")
-- xd36c20: READ (start.dol + cc1 RAM, kit chamber1 NOTES "HANDOFF r20"): HSD's display (0x80248288) concatenates view x the
-- joint's world matrix (0x800B28BC) and, for flags 0x200, calls mkBillBoardMtx 0x802486F0: it keeps the modelview's three
-- COLUMN LENGTHS (= the joint's WORLD scale, 4.0 here: local 10 x 0.267 x 1.5) and the translation, z = (0, 0, 1) (no
-- 0x2000 perspective flag), y = the joint's y re-orthogonalised -> a screen-facing square. The part is ONE quad, local
-- +-6.25 (uv 0..1) -> +-25 world units, centred on the joint: the middle at (0, 40, 0); the four pad copies are JOBJ
-- INSTANCES (flags 0x1000 at the pads' (+-45, 0, 0) / (0, 0, +-45)) of the group 0x80996580 (its own t (0, 20, 0) cancelled)
-- -> each pad's glow centred 20 above its pad. The port's bind numbers (half 17, y 33 / 13) dropped the group's s1.5 joint.
-- true = this placement (the port's quad centroids give x / z = the slot order; y and size from the constants below).
M.LINK_HSD = not (os.getenv and os.getenv("XD36LINKHSD") == "0")
M.LINK_HALF = 6.25 * 4.0
M.LINK_Y_MID, M.LINK_Y_PAD = 40, 20
M.LINK_WHITE = { 255, 255, 255, 255 }
function M.linkCorners(cx, cy, cz, half, R, U, uvs) -- (pure) xd36c20: a billboard quad's world corners from its uvs (u right, v up)
  local out = {}
  for i, t in ipairs(uvs) do
    local a, b = (t[1] - 0.5) * 2 * half, (t[2] - 0.5) * 2 * half
    out[i] = { cx + R[1] * a + U[1] * b, cy + R[2] * a + U[2] * b, cz + R[3] * a + U[3] * b }
  end
  return out
end
function M.drawLinkBB(p, mesh, slots, n, vp, view, wm, w, h)
  local lm = mesh and mesh.mesh
  if not (lm and p.image and slots) then return end
  local g = love.graphics
  local map = lm.getVertexMap and lm:getVertexMap()
  local C = M.LINK_C
  local cx = wm[1] * C[1] + wm[2] * C[2] + wm[3] * C[3] + wm[4]
  local cy = wm[5] * C[1] + wm[6] * C[2] + wm[7] * C[3] + wm[8]
  local cz = wm[9] * C[1] + wm[10] * C[2] + wm[11] * C[3] + wm[12]
  local R, U, Z = { view[1], view[2], view[3] }, { view[5], view[6], view[7] }, { view[9], view[10], view[11] }
  g.push("all"); g.setShader(); g.setDepthMode(); g.setBlendMode("add")
  M.stats.linkBB = 0
  for k = 1, n + 1 do
    local c = slots[k] or M.LINK_NONE
    if M.LINK_HSD then c = M.LINK_WHITE end -- xd36c20: RAM cc1: the slots colour the floor arcs (dfs 1..5), the glow's slot 8 is not a link slot -> the material's grey alone
    local verts, okQ = {}, true
    local hsd -- xd36c20: the game's placement (M.LINK_HSD): world corners per vertex
    if M.LINK_HSD then
      local vs, sx, sz, uvs = {}, 0, 0, {}
      for i = 0, 5 do
        local idx = p.first + 6 * (k - 1) + i
        local vi = map and map[idx] or idx
        vs[i + 1] = { lm:getVertex(vi) }; sx = sx + vs[i + 1][1] / 6; sz = sz + vs[i + 1][3] / 6
        uvs[i + 1] = { vs[i + 1][4] or 0, vs[i + 1][5] or 0 }
      end
      local by = (sx * sx + sz * sz < 25) and M.LINK_Y_MID or M.LINK_Y_PAD
      local wx = wm[1] * sx + wm[2] * by + wm[3] * sz + wm[4]
      local wy = wm[5] * sx + wm[6] * by + wm[7] * sz + wm[8]
      local wz = wm[9] * sx + wm[10] * by + wm[11] * sz + wm[12]
      local ws = math.sqrt(wm[1] * wm[1] + wm[5] * wm[5] + wm[9] * wm[9])
      hsd = { c = M.linkCorners(wx, wy, wz, M.LINK_HALF * ws, R, U, uvs), v = vs }
    end
    for i = 0, 5 do
      local idx = p.first + 6 * (k - 1) + i
      local vi = map and map[idx] or idx
      local v = hsd and hsd.v[i + 1] or { lm:getVertex(vi) }
      local o1, o2, o3 = v[1] - C[1], v[2] - C[2], v[3] - C[3]
      if M.LINK_RAW then o1, o2, o3 = v[1], v[2], v[3] end -- xd36c19: the quad's own numbers as the billboard offsets (see M.LINK_RAW)
      local px, py, pz = cx + R[1] * o1 + U[1] * o2 + Z[1] * o3, cy + R[2] * o1 + U[2] * o2 + Z[2] * o3, cz + R[3] * o1 + U[3] * o2 + Z[3] * o3
      if hsd then px, py, pz = hsd.c[i + 1][1], hsd.c[i + 1][2], hsd.c[i + 1][3] end -- xd36c20
      local qx = vp[1] * px + vp[2] * py + vp[3] * pz + vp[4]
      local qy = vp[5] * px + vp[6] * py + vp[7] * pz + vp[8]
      local qw = vp[13] * px + vp[14] * py + vp[15] * pz + vp[16]
      if qw <= 0.001 then okQ = false; break end
      local K = M.LINK_K
      verts[#verts + 1] = { (qx / qw * 0.5 + 0.5) * w, (0.5 - qy / qw * 0.5) * h, v[4] or 0, v[5] or 0, c[1] / 255 * K, c[2] / 255 * K, c[3] / 255 * K, c[4] / 255 }
    end
    if okQ then
      local m2 = g.newMesh(verts, "triangles", "stream")
      m2:setTexture(p.image)
      g.draw(m2)
      M.stats.linkBB = M.stats.linkBB + 1
    end
  end
  g.pop()
end
-- xd36c20: THE FLOOR ARCS take the link colours (READ, cc1 RAM: the colour slots' MObjs are stage joints dfs 1 .. n + 1 =
-- the flat arcs between the pads in joint order, then the ramp from the middle to the faced pad; material dif ffffff, so
-- the slot RGBA is the arcs' colour). The port merged them per material: the group's arcs part (64 px, additive, gx 5,
-- white) holds n arcs in joint order (r_hole_B ring 4: 4 x 111 corners, quadrants as dfs 1..4), the next part (54
-- corners) the ramp. M.arcRanges splits the arcs part into n angular clusters (the gaps at the pads), ordered by first
-- appearance (= joint order). false = r19 (white arcs).
M.ARC_SLOTS = not (os.getenv and os.getenv("XD36ARCSLOTS") == "0")
function M.angleClusters(angles, n) -- (pure) xd36c20: indices of the n - 1 .. n largest circular gaps -> a cluster id per angle (radians)
  local m = #angles
  if m == 0 then return {} end
  local idx = {}
  for i = 1, m do idx[i] = i end
  table.sort(idx, function(a, b) return angles[a] < angles[b] end)
  local gaps = {}
  for k = 1, m do
    local a, b = angles[idx[k]], (k < m) and angles[idx[k + 1]] or (angles[idx[1]] + 2 * math.pi)
    gaps[#gaps + 1] = { g = b - a, k = k }
  end
  table.sort(gaps, function(a, b) return a.g > b.g end)
  local cuts = {}
  local need = (n <= 1) and 0 or n
  for i = 1, math.min(need, #gaps) do cuts[gaps[i].k] = true end
  local id, cl = 1, {}
  for k = 1, m do cl[idx[k]] = id; if cuts[k] then id = id + 1 end end
  if need > 0 and cuts[m] == nil then -- the run past 2 pi wraps into the first cluster
    for k = 1, m do if cl[idx[k]] == id then cl[idx[k]] = 1 end end
  end
  return cl
end
function M.arcRanges(p, lm, n) -- xd36c20: { { first, count, slot }, ... } for the arcs part (cached per n)
  p._x36arcs = p._x36arcs or {}
  if p._x36arcs[n] then return p._x36arcs[n] end
  local map = lm.getVertexMap and lm:getVertexMap()
  local angles, tris = {}, {}
  for t0 = p.first, p.first + p.count - 1, 3 do
    local sx, sz = 0, 0
    for k = 0, 2 do local vi = map and map[t0 + k] or (t0 + k); local x, _, z = lm:getVertex(vi); sx = sx + x; sz = sz + z end
    angles[#angles + 1] = math.atan2(sz, sx) % (2 * math.pi); tris[#tris + 1] = t0
  end
  local cl = M.angleClusters(angles, n)
  local order, slotOf = {}, {}
  for i = 1, #tris do local c = cl[i]; if c and not slotOf[c] then order[#order + 1] = c; slotOf[c] = #order end end
  local out = {}
  for i = 1, #tris do
    local s = slotOf[cl[i]] or 1
    local last = out[#out]
    if last and last[3] == s and last[1] + last[2] == tris[i] then last[2] = last[2] + 3 else out[#out + 1] = { tris[i], 3, s } end
  end
  p._x36arcs[n] = out
  return out
end
M.MICHAEL = { name = "rinto_0000", clip = 3, speed = 0.5 }
-- (pure) the hologram's variant 0 .. 3 (eff(a, b) -> a link's best multiplier, as Xd20Chamber.effFor)
function M.variant(set, eff)
  if M.ready(set) then return 3 end
  local n = math.min(#(set and set.normals or {}), 4)
  local s = C().BASE[n] or 0
  for i = 1, n do
    local l = eff and C().level(eff(set.normals[i], set.normals[i % n + 1])) or 1
    if l == 2 then s = s + C().SE[n] elseif l == 1 then s = s + C().NEUTRAL[n] end
  end
  if s == 0 then return 0 elseif s == 0x60 then return 2 end
  return 1
end
-- (pure) the colour slots of a set's links: { [slot] = rgba } for slots 1 .. n + 1 (see above)
function M.linkSlots(set, eff)
  local out = {}
  local n = math.min(#(set and set.normals or {}), 4)
  if n == 0 then return out end
  local face = math.max(1, math.min(set.face or 1, n))
  local function col(a, b) if not (a and b) then return M.LINK_NONE end; return M.LINK_RGBA[eff and C().level(eff(a, b)) or 1] end
  out[n + 1] = col(set.shadow, set.normals[face])
  for i = 1, n do
    local pad = ((i - face) % n) + 1
    out[n + 1 - pad] = col(set.normals[i], set.normals[i % n + 1])
  end
  return out
end

-- ---- the cache's pieces ---------------------------------------------------------------------------------
local function rowOf(f, archive, name)
  for _, m in ipairs(f.index and f.index.models or {}) do if m.archive == archive and m.name == name then return m end end
end
function M.camera(f, name)
  f._x36cams = f._x36cams or (function()
    local ok, d = pcall(f.cache.loadLua, f.cache, "data/generated/colosseum_cameras.lua")
    local t = {}
    for _, c in pairs(ok and type(d) == "table" and d or {}) do if type(c) == "table" and c.name then t[c.name] = c end end
    return t
  end)()
  return f._x36cams[name]
end
function M.actor(f, archive, name)
  f._x36act = f._x36act or {}
  local key = archive .. "/" .. name
  if f._x36act[key] ~= nil then return f._x36act[key] or nil end
  local rec = rowOf(f, archive, name)
  local A = require("src.colosseum.field.FieldActor")
  local ok, m = false, nil
  if rec then ok, m = pcall(A.model, f, rec) end
  if not (ok and m and m.mesh) then f._x36act[key] = false; return nil end
  -- (the material clip k follows the joint clip k at the same frame: MatAnim's own setPose wrap)
  local a = A.new(m, nil, 0, 0, 0, 0)
  a.clip, a.frame = false, 0
  f._x36act[key] = a
  return a
end
function M.available(f)
  return f and f.index and rowOf(f, M.ARCH.holo, M.MODEL.holo) ~= nil and M.camera(f, M.CAM.holo) ~= nil
end
-- a POKeMON's .pkx model (species) with its idle clip
function M.mon(f, species)
  f._x36mon = f._x36mon or {}
  if f._x36mon[species] ~= nil then return f._x36mon[species] or nil end
  local okD, d = pcall(require("src.xd.XdBattle").data, f)
  local pk = okD and d and d.pkx
  local archive = pk and pk.species and pk.species[species]
  local S = require("src.colosseum.field.FieldSummary17")
  local rec = archive and S.record(f, archive)
  local A = require("src.colosseum.field.FieldActor")
  local ok, m = false, nil
  if rec then ok, m = pcall(A.model, f, rec) end
  if not (ok and m and m.mesh) then f._x36mon[species] = false; return nil end
  local a = A.new(m, nil, 0, 0, 0, 0)
  local info = pk.models and pk.models[archive]
  local r0 = info and info.mot and info.mot[0]
  local idle = r0 and r0.a and r0.a[1]
  local ci = (idle and m.anims and idle + 1 <= #m.anims.clips) and idle + 1 or A.roleClip(m, nil, "idle")
  a.clip, a.frame = A.clip(m, ci) or false, 0
  a.archive = archive
  f._x36mon[species] = a
  M.stats.models = M.stats.models + 1
  return a
end

-- xd36c3: Michael's hologram in the middle (rinto_0000, file 0x16C9: any archive that carries it)
function M.michael(f)
  if f._x36mi ~= nil then return f._x36mi or nil end
  f._x36mi = false
  for _, m in ipairs(f.index and f.index.models or {}) do
    if m.name == M.MICHAEL.name then
      local a = M.actor(f, m.archive, m.name)
      if a then
        local A = require("src.colosseum.field.FieldActor")
        a.clip = A.clip(a.m, M.MICHAEL.clip + 1) or A.clip(a.m, A.roleClip(a.m, nil, "idle")) or false
        f._x36mi = a
        return a
      end
    end
  end
  return nil
end

-- ---- the hologram render -------------------------------------------------------------------------------
local IDENT = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1 }
-- opts: cam (name), camFrame, clip (stage clip), frame (stage frame), set, f, time, hide (member to skip), only (draw just
-- this member at the middle), colour = { member = {r, g, b, add} }; returns the canvas and the view-projection matrix
function M.renderHolo(f, w, h, opts)
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local E = require("src.colosseum.EventCamera")
  f._x36cv = f._x36cv or {}
  local cv = f._x36cv[w .. "x" .. h]
  if not cv then cv = g.newCanvas(w, h, { dpiscale = 1 }); cv:setFilter("linear", "linear"); f._x36cv[w .. "x" .. h] = cv end
  -- xd36c3: the stage of the set's variant (0x8028D4E4; the ceremony's cameras are r_hole_rl's own: variant 3)
  f._x36eff = f._x36eff or C().effFor(f)
  local vi = opts.variant or ((opts.cam and opts.cam ~= M.CAM.holo) and 3) or M.variant(opts.set, f._x36eff)
  local V = M.VARIANTS[vi] or M.VARIANTS[3]
  local stage = M.actor(f, V.arch, V.model)
  if not (stage and M.groups(stage)) then vi, V = 3, M.VARIANTS[3]; stage = M.actor(f, M.ARCH.holo, M.MODEL.holo) end
  M.lastVariant = vi
  local cam = M.camera(f, opts.cam or V.cam) or M.camera(f, opts.cam or M.CAM.holo) -- xd36c3: the variant's own overview camera (0x801971C8 with 0x18E0 / 0x18DA / 0x18DD / 0x18D7 | 0x1800)
  local ex, ey, ez, ax, ay, az, fov = 0, 93, 140, 0, 0.6, 1.1, 45
  if cam then ex, ey, ez, ax, ay, az, fov = E.at(cam, math.max(0, math.min(cam.frames or 0, opts.camFrame or 0))) end
  if not opts.cam and M.OVERVIEW and vi ~= 3 then ex, ey, ez, ax, ay, az, fov = unpack(M.OVERVIEW) end
  if opts.camAt then ex, ey, ez, ax, ay, az, fov = unpack(opts.camAt) end
  M.stats.lastCam = { ex, ey, ez, ax, ay, az, fov, opts.cam, opts.camFrame, w, h } -- xd36c21: the camera this frame really used (kit logs)
  local view = MM.lookAt(ex, ey, ez, ax, ay, az)
  local proj = MM.perspective(math.rad(fov or 45), M.ASPECT or (w / h), 0.5, 20000)
  local vp = MM.mul4(proj, view)
  g.push("all")
  g.origin(); g.setScissor()
  g.setCanvas({ cv, depth = true })
  g.clear(0, 0, 0, 1, true, 1)
  local set = opts.set
  local n = math.min(4, #(set and set.normals or {}))
  local pads = { ring = {} }
  if stage then
    local A = require("src.colosseum.field.FieldActor")
    local G = M.groups(stage)
    stage.m.mesh._x36hide = G and G.hideFor(n) or nil
    stage.clip = A.clip(stage.m, opts.clip or M.groupClip(stage, n)) or false
    stage.frame = stage.clip and (opts.frame or 0) % math.max(1, stage.clip.frames) or 0
    stage.facing = opts.spin or M.spinFor(vi, opts.time or 0) -- xd36c18 (was M.spin)
    if opts.stageTint then local t = opts.stageTint; g.setColor(t[1] / 128, t[2] / 128, t[3] / 128, 1) else g.setColor(1, 1, 1, 1) end
    -- xd36c3: the links' light arcs coloured from code (M.linkSlots): the group's arc part (a 64 x 64 additive picture, grey
    -- 0x33 material, one quad - 6 corners - per colour slot, n + 1 of them) drawn as one sub-part per slot with its colour.
    -- ASSUMPTION (not read): the part's quads are in slot order.
    local mesh = stage.m.mesh
    local saved = mesh.parts
    local slots = (vi ~= 0 and n > 0) and M.linkSlots(set, f._x36eff) or nil
    local arcPart -- xd36c19
    if slots and saved then
      local list = {}
      local arcsP, rampP -- xd36c20: the group's floor arcs + ramp (see M.ARC_SLOTS)
      if M.ARC_SLOTS then
        local cand = {}
        for _, p in ipairs(saved) do local d = p.diffuse; if p.image and p.image:getWidth() == 64 and p.blend == "add" and p.gxCode == 5 and d and d[1] > 0.99 and d[2] > 0.99 and d[3] > 0.99 then cand[#cand + 1] = p end end
        if #cand == 8 and cand[2 * n] and cand[2 * n].count == 54 then arcsP, rampP = cand[2 * n - 1], cand[2 * n] end
      end
      for _, p in ipairs(saved) do
        local d = p.diffuse
        local done -- xd36c20
        if p == arcsP then
          local okR, rs = pcall(M.arcRanges, p, mesh.mesh, n)
          if okR and rs then
            for _, r in ipairs(rs) do local c = slots[r[3]] or M.LINK_NONE; list[#list + 1] = setmetatable({ first = r[1], count = r[2], diffuse = { c[1] / 255, c[2] / 255, c[3] / 255, c[4] / 255 } }, { __index = p }) end
            M.stats.arcSlots = #rs; done = true
          else M.stats.arcErr = tostring(rs) end
        elseif p == rampP then local c = slots[n + 1] or M.LINK_NONE; list[#list + 1] = setmetatable({ diffuse = { c[1] / 255, c[2] / 255, c[3] / 255, c[4] / 255 } }, { __index = p }); done = true end
        local arc = not done and p.image and p.image:getWidth() == 64 and p.blend == "add" and p.gxCode == 4 and d and math.abs(d[1] - 0.2) < 0.01 and math.abs(d[2] - 0.2) < 0.01 and p.count == 6 * (n + 1)
        if arc and M.LINK_QUADS == false then
          M.stats.arcs = (M.stats.arcs or 0) + 1 -- xd36c8: not drawn (see M.LINK_QUADS)
          arcPart = p -- xd36c19: drawn as the joint's billboard glows below (M.LINK_BB)
        elseif arc then
          for k = 1, n + 1 do
            local c = slots[k] or M.LINK_NONE
            local q = setmetatable({ first = p.first + 6 * (k - 1), count = 6, diffuse = { c[1] / 255, c[2] / 255, c[3] / 255, c[4] / 255 } }, { __index = p })
            if M.ARC_DBG then q.zRec, q.zFunc, q.zWrite, q.blend, q.diffuse, q.image = true, "always", false, "alpha", { 1, 0, 0, 1 }, nil end
            list[#list + 1] = q
          end
          M.stats.arcs = (M.stats.arcs or 0) + 1
        elseif not done then list[#list + 1] = p end
      end
      mesh.parts = list
    end
    if opts.dropPart and saved then local l2 = {}; for _, p in ipairs(mesh.parts) do if not opts.dropPart(p) then l2[#l2 + 1] = p end end; mesh.parts = l2 end -- xd36c15: a caller's part filter (Xd36Ceremony.isLiftGlow)
    pcall(stage.draw, stage, vp, view, { flipY = -1, texMatrix = true })
    mesh.parts = saved
    local sk = stage.m.mesh.skin and stage.m.mesh.skin.skeleton
    local wm = stage:world()
    if arcPart and M.LINK_BB then local okB, eB = pcall(M.drawLinkBB, arcPart, mesh, slots, n, vp, view, wm, w, h); if not okB then M.stats.linkErr = tostring(eB) end end -- xd36c19
    local function at(j)
      local wj = sk and sk.world[j]
      if not wj then return nil end
      local x, y, z = wj[4], wj[8], wj[12]
      local sc = math.sqrt(wj[1] * wj[1] + wj[5] * wj[5] + wj[9] * wj[9]) * math.sqrt(wm[1] * wm[1] + wm[5] * wm[5] + wm[9] * wm[9]) -- xd36c3: the joint's scale (0x800F8110 flags 7)
      local yaw = math.deg(math.atan2(wm[1] * wj[3] + wm[2] * wj[7] + wm[3] * wj[11], wm[1] * wj[1] + wm[2] * wj[5] + wm[3] * wj[9])) -- xdch24: the joint's world yaw (M.JOINT_YAW24)
      return { wm[1] * x + wm[2] * y + wm[3] * z + wm[4], wm[5] * x + wm[6] * y + wm[7] * z + wm[8], wm[9] * x + wm[10] * y + wm[11] * z + wm[12], sc, yaw }
    end
    local grp = G and G.list[math.max(1, n)]
    for i, j in ipairs(grp and grp.pads or {}) do pads.ring[i] = at(j) end
    pads.mid = grp and grp.mid and at(grp.mid) or { 0, M.MID_Y, 0 }
    local AT = M.attach(stage, n) -- xd36c4: the game's own attach nodes (0x803C7A7C -> 0x800FC918), when found
    if AT then pads.ring = {}; for p, j in ipairs(AT.ring) do pads.ring[p] = at(j) end; pads.mid = at(AT.shadow) or pads.mid; M.stats.attach = (M.stats.attach or 0) + 1; M.stats.nodeS = { pads.mid[4], pads.ring[1] and pads.ring[1][4] } end
    stage.m.mesh._x36hide = nil
  end
  local list = {}
  M.stats.lastPads = pads -- xdch23: the pads this frame really used (kit logs: the +416 member height vs Dolphin RAM (0, 20, 0))
  if set and set.shadow and opts.hide ~= set.shadow then list[#list + 1] = { m = set.shadow, p = pads.mid, shadow = true } end
  -- xd36c2: the facing byte (+0x3D4, ROTATE) turns the RING round the Shadow POKeMON: member face + k stands on pad 1 + k, the
  -- faced one on pad 1, which the Shadow POKeMON faces (Dolphin, kit chamber1 frames/f0 .. f3: the byte 0 .. 3 moves the members
  -- one pad each; the Shadow POKeMON keeps the stage's own direction and turns with the stage)
  local nr = #pads.ring
  local face = math.max(1, math.min(set and set.face or 1, math.max(1, n)))
  for i, m in ipairs(set and set.normals or {}) do
    local pi = nr > 0 and ((i - face) % nr) + 1 or nil
    if m ~= opts.hide and pi and pads.ring[pi] then list[#list + 1] = { m = m, p = pads.ring[pi] } end
  end
  if opts.only then list = { { m = opts.only, p = pads.mid, shadow = false } } end
  local layer2 = M.LAYER2 and not opts.solid and #list > 0 -- xd36c7: the members on their own layer, added afterwards
  local function drawMichael()
    if stage and M.MICHAEL and not opts.noMichael and not opts.only then -- xd36c3: Michael on the stage's middle (0x80088DF0 ..)
      local mi = M.michael(f)
      if mi then
        mi.x, mi.y, mi.z, mi.facing = 0, 0, 0, stage.facing or 0
        if mi.clip then mi.frame = ((opts.time or 0) * 60 * M.MICHAEL.speed) % math.max(1, mi.clip.frames) end
        g.setColor(1, 1, 1, 1)
        pcall(mi.draw, mi, vp, view, { flipY = -1, texMatrix = true })
      end
    end
  end
  -- xd36c7: Michael is on layer 0 with the stage (his layer bytes 00 09): drawn before the members' layer replaces the depth
  if layer2 then drawMichael() end
  if layer2 then
    f._x36mcv = f._x36mcv or {}
    local mcv = f._x36mcv[w .. "x" .. h]
    if not mcv then mcv = g.newCanvas(w, h, { dpiscale = 1 }); mcv:setFilter("linear", "linear"); f._x36mcv[w .. "x" .. h] = mcv end
    g.setCanvas({ mcv, depth = true })
    g.clear(0, 0, 0, 0, true, 1)
    layer2 = mcv
    if M.ZLAYER23 then -- xdch23: layer 9 "model z layer" (Michael's 2nd layer byte) runs BEFORE layer 2 and keeps its depth
      g.setColorMask(false, false, false, false) -- xdch23: its colour + alpha are cleared after it (flags 0x18), depth is not
      drawMichael()
      g.setColorMask(true, true, true, true)
      g.setCanvas({ mcv, depth = true }) -- xdch23: (drawMichael may leave other state; the members draw into the same depth)
      M.stats.zlayer = (M.stats.zlayer or 0) + 1
    end
  end
  for _, it in ipairs(list) do
    local a = it.p and M.mon(f, it.m.species)
    if a then
      a.x, a.y, a.z = it.p[1], it.p[2] + (opts.lift or 0) + (it.shadow and M.LAYER2 and M.SHADOW_DY[it.m.species] or 0), it.p[3] -- xd36c7: 0x800899D4's lift
      -- xd36c2: NO camera facing. The members stand on the turning stage: a ring member faces the middle, the Shadow
      -- POKeMON faces the member its SET's facing byte names (+0x3D4, ROTATE) - both turn with the stage (the pads'
      -- positions already carry the turn). RECONSTRUCTED from Dolphin (the module's placement code is not read).
      local tx, tz = 0, 0
      if it.shadow then
        local fp = pads.ring[1] -- the faced member's pad (above)
        if fp then tx, tz = fp[1], fp[3] else tx, tz = a.x + math.sin(math.rad(stage and stage.facing or 0)), a.z + math.cos(math.rad(stage and stage.facing or 0)) end
      end
      a.facing = (opts.faceYaw and opts.faceYaw(it)) or (M.JOINT_YAW24 and not it.shadow and it.p[5]) or math.deg(math.atan2(tx - a.x, tz - a.z)) -- xdch24: a ring member takes its attach joint's yaw (M.JOINT_YAW24)
      if a.clip then a.frame = ((opts.time or 0) * 60 * 0.5) % math.max(1, a.clip.frames) end
      local col = opts.colour and opts.colour[it.m]
      local rec = a.m.rec
      local hgt = rec and rec.bmax and rec.bmin and (rec.bmax[2] - rec.bmin[2]) or 0
      -- xd36c3: from code the member is attached to its stage joint with flags 7 (0x800F8110): its own size times the
      -- joint's scale (M.NATIVE); r1 / r2 drew every member MON_H units tall (by eye). The port's pad joints are not the
      -- game's attach nodes, so their scale is not used: one factor M.NATIVE_K for all (by eye)
      local code = M.LAYER2 and not opts.native and M.memberScale(require("src.xd.Xd30Evo").sizeClass(f, a.archive), it.m.species, rec and rec.bmin, rec and rec.bmax) -- xd36c7: 0x80089918
      if code then a.scale36 = code; M.stats.sized = (M.stats.sized or 0) + 1
      elseif M.NATIVE then a.scale36 = opts.native and 1 or M.NATIVE_K else a.scale36 = opts.native and 1 or ((hgt > 0.01) and M.MON_H / hgt or 1) end
      if not a._x36world then -- the hologram shows every POKeMON at one height (Dolphin: EEVEE, WOOPER, MAREEP, TEDDIURSA alike)
        a._x36world = true
        local ow = a.world
        a.world = function(self) local w0 = ow(self); local k = self.scale36 or 1; if k == 1 then return w0 end
          return { w0[1] * k, w0[2] * k, w0[3] * k, w0[4], w0[5] * k, w0[6] * k, w0[7] * k, w0[8], w0[9] * k, w0[10] * k, w0[11] * k, w0[12], 0, 0, 0, 1 } end
      end
      g.setColor(1, 1, 1, 1)
      if layer2 and M.HOLO_LIGHTS then M.drawLit(a, vp, view, M.HOLO_LIGHTS_V[vi] or M.HOLO_LIGHTS) -- xd36c10: the hologram's own lights (GX channel); xd36c11: by variant
      else pcall(a.draw, a, vp, view, { flipY = -1, texMatrix = true }) end
      if it.shadow and opts.tint then pcall(require("src.colosseum.battle.fx.Tint4").apply, a, vp, opts.tint) end
      local isShadow = it.shadow and it.m.shadow and not it.m.purified and (it.m.heart or 0) > 0
      local add = col or (isShadow and (M.AURA_FALLBACK or not M.AURA_EVENT) and { 0.55, 0.35, 0.75, 0.8 + 0.2 * math.sin((opts.time or 0) * 5) }) -- xd36c5: the by-eye violet pass retired for the aura event or (not opts.solid and not it.shadow and not layer2 and M.PALE) or nil -- xd36c7: no pale pass with the layer
      if add then -- the hologram's pale pass (ring) / the Shadow POKeMON's violet aura (RECONSTRUCTED look): Tint4's colour passes (128 = unchanged)
        local k = add[4] or 1
        pcall(require("src.colosseum.battle.fx.Tint4").apply, a, vp, { 128 + 127 * add[1] * k, 128 + 127 * add[2] * k, 128 + 127 * add[3] * k })
        g.setBlendMode("alpha")
      end
      it.a = a
    end
  end
  if layer2 and opts.layer2Extra and M.PTCL_LAYER2 ~= false then -- xd36c10: the particles are on layer 2 too (the real layer, efb1)
    g.setDepthMode(); g.setShader(); g.setColor(1, 1, 1, 1)
    local ok = pcall(opts.layer2Extra, vp, view)
    opts._layer2Extra = ok
    g.setBlendMode("alpha")
  end
  if layer2 and M.DUMP_L2 then g.setCanvas(); pcall(M.DUMP_L2, layer2); M.DUMP_L2 = nil end -- xd36c10: harness aid (the layer alone)
  if layer2 then -- xd36c7: layer 6's pass: the members' picture added over the stage (dst + texC x texA), no depth
    g.setCanvas({ cv, depth = true })
    g.push(); g.origin()
    g.setDepthMode(); g.setShader()
    g.setBlendMode("add", M.L2_PREMUL == false and "alphamultiply" or "premultiplied") -- xd36c11: the real layer's alpha is 255 everywhere (EFB without alpha): its colour added as is - additive particles leave the canvas alpha 0 and vanished under alphamultiply
    g.setColor(1, 1, 1, 1)
    g.draw(layer2, 0, 0)
    g.setBlendMode("alpha")
    g.pop()
    M.stats.layer2 = (M.stats.layer2 or 0) + 1
  end
  if not layer2 then drawMichael() end
  if opts.extra then g.setColor(1, 1, 1, 1); pcall(opts.extra, vp, view) end
  g.setCanvas(); g.pop()
  g.setColor(1, 1, 1, 1)
  M.stats.holo = M.stats.holo + 1
  return cv, vp, pads, list
end

-- (pure) the stage's turn (degrees) at t seconds: RECONSTRUCTED from Dolphin (the ring turns about 12 degrees a second;
-- r_hole_rl's own clips do not turn it - the module does)
M.SPIN = -12.9 -- xd36c2: Dolphin's full revolution (kit chamber1 frames/frev): one turn in about 28 s, a member going right -> front
function M.spin(t) return ((t or 0) * M.SPIN) % 360 end
-- xd36c18: the READY stage (variant 3, r_hole_rl) does not turn: Dolphin RAM (kit chamber1 states c1 / rlidle = 6 s idle /
-- c416 / c540 / c660, tools/roots17.py) has the members' roots on the z axis at (0, 0, +-45) every time (the B stage of cb1 is
-- turned). XD36RLSPIN=1 = r17 (turning).
M.RL_STILL = not (os.getenv and os.getenv("XD36RLSPIN") == "1")
function M.spinFor(vi, t) if vi == 3 and M.RL_STILL then return 0 end; return M.spin(t) end -- xd36c18

-- xd36c4: THE ATTACH NODES FROM CODE. 0x80088608 attaches the Shadow POKeMON to node J = table[0] and the member on pad p
-- to node table[p] (0x803C7A7C[v][n][k] -> common_rel byte +6); 0x800FC918(copy, J) = the J-th joint of a depth-first walk
-- (0x80252E40 with the counter callback 0x80101044, root = 0) under the copy's root for the count. Decoded for every
-- variant and count (the tables agree): ring pad p -> J = n + 1 + p, the Shadow POKeMON -> J = 2n + 2 (A, n = 0: 2).
-- The port's skeletons are stored depth-first (kit chamber1 r36joints), so node J of the subtree at joint r = joint r + J;
-- r = the joint whose nodes n + 2 .. 2n + 1 are pads (radius 45 on the floor) and node 2n + 2 is on the axis.
function M.attachJ(n) local t = { shadow = 2 * n + 2, ring = {} }; for p = 1, n do t.ring[p] = n + 1 + p end; return t end
function M.attach(stage, n)
  local m = stage and stage.m
  local sk = m and m.mesh and m.mesh.skin and m.mesh.skin.skeleton
  if not sk or n < 1 then return nil end
  m._x36at = m._x36at or {}
  if m._x36at[n] ~= nil then return m._x36at[n] or nil end
  sk:pose(nil, 0)
  local J = M.attachJ(n)
  local function under(j, r) local x, k = j, 0; while x and x > 0 and k < 64 do if x == r then return true end; x = sk.joints[x].parent; k = k + 1 end; return false end
  local found = false
  for r = 1, sk.n - J.shadow do
    local ok = true
    for p = 1, n do local j = r + J.ring[p]; local w = sk.world[j]
      if not (w and under(j, r) and math.abs(math.sqrt(w[4] * w[4] + w[12] * w[12]) - 45) < 1.5 and math.abs(w[8]) < 1) then ok = false; break end end
    local js = r + J.shadow; local ws = sk.world[js]
    if ok and ws and under(js, r) and math.abs(ws[4]) < 0.5 and math.abs(ws[12]) < 0.5 then found = { root = r, shadow = js, ring = {} }; for p = 1, n do found.ring[p] = r + J.ring[p] end; break end
  end
  m._x36at[n] = found
  return found or nil
end

-- r_hole_rl's PAD GROUPS: the stage holds one group of pads for each count of ring members (1 .. 4: a pad at radius 45,
-- two opposite, three at 120 degrees, four at 90) under one parent each, every group with its own middle (a joint at
-- y 40 on the axis); the game shows the group of the SET's count. Found from the rest pose (the pads: joints at radius
-- 45 on the floor; the group: the pads' ancestor under the stage's common ancestor). hideFor(n) = the joints of the
-- other groups (their skinning collapsed while drawn).
function M.groups(stage)
  local m = stage and stage.m
  if not (m and m.mesh and m.mesh.skin) then return nil end
  if m._x36g ~= nil then return m._x36g or nil end
  local sk = m.mesh.skin.skeleton
  local joints = sk.joints
  sk:pose(nil, 0)
  local function chain(j) local t = {}; local x = j; local n = 0; while x and x > 0 and n < 64 do t[#t + 1] = x; x = joints[x].parent; n = n + 1 end; return t end
  local pads = {}
  for j = 1, sk.n do
    local w = sk.world[j]
    local r = math.sqrt(w[4] * w[4] + w[12] * w[12])
    if math.abs(r - 45) < 1.5 and math.abs(w[8]) < 1 then pads[#pads + 1] = j end
  end
  -- the common ancestor of every pad; each pad's group root = its ancestor right under it
  local common
  if #pads > 0 then
    local first = chain(pads[1])
    for _, c in ipairs(first) do
      local all = true
      for _, p in ipairs(pads) do local found = false; for _, x in ipairs(chain(p)) do if x == c then found = true; break end end; if not found then all = false; break end end
      if all then common = c; break end
    end
  end
  local roots, byRoot = {}, {}
  for _, p in ipairs(pads) do
    local ch = chain(p)
    local root
    for i, x in ipairs(ch) do if ch[i + 1] == common then root = x; break end end
    if root then
      if not byRoot[root] then byRoot[root] = { root = root, pads = {}, at = {} }; roots[#roots + 1] = byRoot[root] end
      local w = sk.world[p]
      local key = ("%d,%d"):format(math.floor(w[4] + 0.5), math.floor(w[12] + 0.5)) -- a pad's several joints count once
      if not byRoot[root].at[key] then byRoot[root].at[key] = true; table.insert(byRoot[root].pads, p) end
    end
  end
  local G = { list = {}, roots = roots }
  for _, gr in ipairs(roots) do
    -- the group's joints (the root's subtree) and its middle (on the axis, highest up to 40)
    gr.set = {}
    for j = 1, sk.n do for _, x in ipairs(chain(j)) do if x == gr.root then gr.set[j] = true; break end end end
    local best
    for j in pairs(gr.set) do local w = sk.world[j]; if math.abs(w[4]) < 0.5 and math.abs(w[12]) < 0.5 and math.abs(w[8] - M.MID_Y) < 3 then best = best or j end end
    gr.mid = best
    -- the pads in order: the front one (largest z) first, then round the circle
    table.sort(gr.pads, function(a, b)
      local wa, wb = sk.world[a], sk.world[b]
      return (math.atan2(wa[4], wa[12]) % (2 * math.pi)) < (math.atan2(wb[4], wb[12]) % (2 * math.pi))
    end)
    local k = #gr.pads
    if k >= 1 and k <= 4 and not G.list[k] then G.list[k] = gr end
  end
  function G.hideFor(n)
    local keep = G.list[math.max(1, n)]
    local hide = {}
    local k = keep and #keep.pads or 0
    for _, gr in ipairs(G.roots) do if #gr.pads ~= k then for j in pairs(gr.set) do hide[j] = true end end end -- xd36c2: every subtree of another count (pads and their glows: several roots per count)
    return hide
  end
  -- xd36c2: the pose hides the other groups by their joints' SCALE (Skeleton.chanHook: channels 7 .. 9 = 0 before the
  -- world matrices: the subtree collapses whatever its vertices are bound to; r1's palette zeroing missed them)
  if not sk._x36wrap then
    sk._x36wrap = true
    local mesh = m.mesh
    local prev = sk.chanHook
    sk.chanHook = function(self, chan, ...)
      if prev then pcall(prev, self, chan, ...) end
      local hide = mesh._x36hide
      if hide then for j in pairs(hide) do local c = chan[j]; if c then c[7], c[8], c[9] = 1e-4, 1e-4, 1e-4 end end end
    end
  end
  m._x36g = (#roots > 0) and G or false
  return m._x36g or nil
end

-- xd36c2: a member's small 3D picture (its own .pkx model and idle clip, front on, transparent behind) for the edit screen
function M.icon(f, m, cx, cy, r, t)
  local a = M.mon(f, m.species)
  if not a then return false end
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local px = math.max(16, math.floor(r * 2))
  f._x36icv = f._x36icv or {}
  local cv = f._x36icv[px]
  if not cv then cv = g.newCanvas(px, px, { dpiscale = 1 }); f._x36icv[px] = cv end
  local rec = a.m.rec
  local h = rec and rec.bmax and (rec.bmax[2] - rec.bmin[2]) or 5
  local cyw = rec and rec.bmax and (rec.bmax[2] + rec.bmin[2]) / 2 or 2.5
  local d = h * 1.9
  local view = MM.lookAt(0, cyw + h * 0.15, d, 0, cyw, 0)
  local proj = MM.perspective(math.rad(35), 1, 0.05, 500)
  a.x, a.y, a.z, a.facing = 0, 0, 0, 25
  local k0 = a.scale36; a.scale36 = 1
  if a.clip then a.frame = ((t or 0) * 30) % math.max(1, a.clip.frames) end
  g.push("all"); g.origin(); g.setScissor()
  g.setCanvas({ cv, depth = true }); g.clear(0, 0, 0, 0, true, 1)
  g.setColor(1, 1, 1, 1)
  pcall(a.draw, a, MM.mul4(proj, view), view, { flipY = -1, texMatrix = true })
  g.setCanvas(); g.pop()
  a.scale36 = k0
  g.setColor(1, 1, 1, 1)
  g.draw(cv, cx - px / 2, cy - px / 2)
  return true
end

-- the edit screen's backdrop: relive_csr through cam_relive_csr
function M.renderCsr(f, w, h)
  local g = love.graphics
  local MM = require("src.colosseum.render.ModelMesh")
  local E = require("src.colosseum.EventCamera")
  f._x36cv2 = f._x36cv2 or {}
  local cv = f._x36cv2[w .. "x" .. h]
  if not cv then cv = g.newCanvas(w, h, { dpiscale = 1 }); f._x36cv2[w .. "x" .. h] = cv end
  local a = M.actor(f, M.ARCH.csr, M.MODEL.csr)
  local cam = M.camera(f, M.CAM.csr)
  g.push("all"); g.origin(); g.setScissor()
  g.setCanvas({ cv, depth = true })
  g.clear(0, 0, 0, 1, true, 1)
  if a and cam then
    local ex, ey, ez, ax, ay, az, fov = E.at(cam, 0)
    local view = MM.lookAt(ex, ey, ez, ax, ay, az)
    local proj = MM.perspective(math.rad(fov or 41.5), w / h, 0.1, 20000)
    g.setColor(1, 1, 1, 1)
    pcall(a.draw, a, MM.mul4(proj, view), view, { flipY = -1, texMatrix = true })
  end
  g.setCanvas(); g.pop()
  return cv
end

-- ---- the screen ------------------------------------------------------------------------------------------
local S = {}
S.__index = S
M.Screen = S

function M.new(ch)
  local f = ch.f
  local self = setmetatable({ ch = ch, f = f, st = ch.st, k = 1, mode = "holo", t = 0, fade = 1, sel = 1, cur = 1, ques = nil }, S)
  self.ui = (function() local ok, u = pcall(function() return require("src.xd.Xd7Ui").get(f) end); return ok and u or nil end)()
  self.doc = W().doc(f.cache)
  self.text = ch.text or {}
  M.stats.opened = M.stats.opened + 1
  self:song(M.SONG)
  return self
end

function S:msg(id, fb)
  local s = self.text[id]
  if not s or s == "" then local okL, t = pcall(H().label, self.f, id, fb); s = okL and t or fb end
  s = tostring(s or fb or ""):gsub("\1\7", ""):gsub("\1%z", " "):gsub("\1.", "")
  return s
end
function S:fill(id, name, fb)
  local s = self.text[id] or fb or ""
  s = s:gsub("\0012", name or ""):gsub("\1%z", "\n"):gsub("\1\3", "\n"):gsub("\1\7", ""):gsub("\1.", "")
  return s
end
function S:song(name)
  pcall(function()
    local Mu = require("src.xd.XdMusic")
    if not self.prevSong then self.prevSong = tonumber(tostring(Mu.status()):match("%(sound (%d+)")) or false end
    local d = require("src.xd.Xd5Import").load(self.f.cache)
    local id = require("src.xd.Xd27Ceremony").soundByName(d, name)
    if id then Mu.play(self.f.cache, id) end
  end)
end
function S:leave()
  local ch = self.ch
  pcall(function() require("src.xd.XdState").save(self.st) end)
  if self.prevSong then pcall(require("src.xd.XdMusic").play, self.f.cache, self.prevSong) end
  ch.phase, ch.closed = "out", true
  if ch.onClose then ch.onClose(ch) end
end
function S:sfx(what) pcall(H().play, self.f, H().SET1[what]) end
function S:set(k) return self.st.chamber20.sets[k or self.k] end

-- ---- input ----
function S:update(dt)
  dt = math.min(dt or 0, 0.1)
  self.t = self.t + dt
  if self.cer then self.cer:update(dt); return end
  if (self.mode == "holo" or self.mode == "cmd") and M.AMB_ON ~= false then pcall(self.ambient, self, dt) end
  if self.closing then
    self.fade = math.min(1, self.fade + dt / M.FADE)
    if self.fade >= 1 then self.closing = nil; local fn = self.after; self.after = nil; if fn then fn() end end
  else
    self.fade = math.max(0, self.fade - dt / M.FADE)
  end
  if self.toast then self.toast.t = self.toast.t - dt; if self.toast.t <= 0 then self.toast = nil end end
end
function S:go(fn) if self.closing then return end; self.closing, self.after = true, fn end

function S:items()
  return { { key = "edit", label = self:msg(M.TXT.edit, "EDIT") }, { key = "switch", label = self:msg(M.TXT.switch, "SWITCH") }, { key = "cancel", label = self:msg(M.TXT.cancel, "CANCEL") } }
end
function S:memberItems()
  local t = { { key = "move", label = self:msg(M.TXT.move, "MOVE") } }
  local set = self:set()
  if self.mm and self.mm.m == set.shadow and #set.normals > 1 then t[#t + 1] = { key = "rotate", label = self:msg(M.TXT.rotate, "ROTATE") } end -- xd36c2: the Shadow POKeMON turns to the next member (53522; Xd20Chamber.rotate)
  t[#t + 1] = { key = "summary", label = self:msg(M.TXT.summary, "SUMMARY") }
  t[#t + 1] = { key = "cancel", label = self:msg(M.TXT.cancel2, "CANCEL") }
  return t
end

-- the edit screen's cursor stops: the nodes, then PC/PARTY POKeMON, BACK
function S:stops()
  local set = self:set()
  local t = {}
  for _, n in ipairs(M.nodes(#set.normals, self.held ~= nil)) do t[#t + 1] = n end
  t[#t + 1] = { btn = "pc", x = 305, y = 428 }
  t[#t + 1] = { btn = "back", x = 558, y = 428 }
  return t
end
function S:memberAt(stop)
  local set = self:set()
  if not stop then return nil end
  if stop.mid then return set.shadow end
  if stop.ring then return set.normals[stop.ring] end
end

function S:ask(id, onYes, onNo)
  self.ques = { id = id, yes = true, onYes = onYes, onNo = onNo }
end

function S:switchSet(d)
  self.k = (self.k - 1 + d) % 9 + 1
  self.cur = math.min(self.cur, #self:stops())
  self:sfx("cursor")
end

function S:press(key)
  if self.cer then return self.cer:press(key) end -- xd36c4: the ceremony gets its keys (r1 .. r3 swallowed them: the line could never be closed, the purify never ran)
  if self.closing then return true end
  local A = (key == "return" or key == "space" or key == "z" or key == "kpenter")
  local B = (key == "escape" or key == "backspace" or key == "x")
  local Z = (key == "c" or key == "tab")
  local up, dn, lf, rt = key == "up" or key == "w", key == "down" or key == "s", key == "left" or key == "a", key == "right" or key == "d"
  local Lb, Rb = key == "q" or key == "pageup", key == "e" or key == "pagedown"
  if self.sum38 then local S38 = require("src.xd.Xd38Summary"); pcall(S38.overlayKey, self.sum38, key); if S38.overlayDone(self.sum38) then self.sum38 = nil end; return true end -- xd36c2 (xd38m)
  if self.toast then if A or B then self.toast = nil end; return true end
  if self.ques then -- YES / NO
    local q = self.ques
    if up or dn then q.yes = not q.yes; self:sfx("cursor")
    elseif A or B then
      local yes = q.yes and not B
      self.ques = nil
      self:sfx(B and "cancel" or "decide")
      if yes then if q.onYes then q.onYes() end elseif q.onNo then q.onNo() end
    end
    return true
  end
  if self.mode == "holo" then
    if Lb or lf then self:switchSet(-1)
    elseif Rb or rt then self:switchSet(1)
    elseif A then
      self:sfx("decide")
      if M.ready(self:set()) then self:ceremony()
      else self.mode, self.sel = "cmd", 1 end
    elseif B then
      self:sfx("cancel")
      self:ask(M.TXT.contView, nil, function() self:go(function() self:leave() end) end)
    end
  elseif self.mode == "cmd" then
    local items = self:items()
    if up then self.sel = (self.sel - 2) % #items + 1; self:sfx("cursor")
    elseif dn then self.sel = self.sel % #items + 1; self:sfx("cursor")
    elseif B then self.mode = "holo"; self:sfx("cancel")
    elseif A then
      local it = items[self.sel]
      self:sfx("decide")
      if it.key == "edit" then self:go(function() self.mode, self.cur = "edit", 1; M.stats.edit = M.stats.edit + 1 end)
      elseif it.key == "switch" then
        for d = 1, 8 do local s2 = self:set((self.k - 1 + d) % 9 + 1); if s2.shadow or #s2.normals > 0 then self.k = (self.k - 1 + d) % 9 + 1; break end end
        self.mode = "holo"
      else self.mode = "holo" end
    end
  elseif self.mode == "edit" then
    local stops = self:stops()
    if self.mm then -- the member's menu
      local items = self:memberItems()
      if up then self.mm.sel = (self.mm.sel - 2) % #items + 1; self:sfx("cursor")
      elseif dn then self.mm.sel = self.mm.sel % #items + 1; self:sfx("cursor")
      elseif B then self.mm = nil; self:sfx("cancel")
      elseif A then
        local it = items[self.mm.sel]
        local m = self.mm.m
        self.mm = nil
        self:sfx("decide")
        if it.key == "move" then self:take(m) elseif it.key == "rotate" then C().rotate(self.st, self.k)
        elseif it.key == "summary" then local okS, o = pcall(function() return require("src.xd.Xd38Summary").overlay(self.f, { m }, 1) end); if okS then self.sum38 = o end end -- xd36c2 (XD SUMMARY xd38m): the real summary screen
      end
      return true
    end
    if Lb then self:switchSet(-1)
    elseif Rb then self:switchSet(1)
    elseif up or lf then self.cur = (self.cur - 2) % #stops + 1; self:sfx("cursor")
    elseif dn or rt then self.cur = self.cur % #stops + 1; self:sfx("cursor")
    elseif Z then self:openPick()
    elseif A then
      local s = stops[self.cur]
      if s.btn == "pc" then self:openPick()
      elseif s.btn == "back" then self:sfx("decide"); self:ask(M.TXT.contEdit, nil, function() self:go(function() self.mode = "holo" end) end)
      elseif self.held then self:put(s)
      else
        local m = self:memberAt(s)
        if m then self.mm = { m = m, sel = 1 }; self:sfx("decide") end
      end
    elseif B then
      self:sfx("cancel")
      if self.held then self:unhold()
      else self:ask(M.TXT.contEdit, nil, function() self:go(function() self.mode = "holo" end) end) end
    end
  elseif self.mode == "pick" then
    self:pickKey(A, B, Z, up, dn, lf, rt)
  end
  return true
end

-- ---- holding / placing (the game's own way: pick a member up, put it on a spot; Xd20Chamber keeps the rule) ----
function S:take(m)
  local set = self:set()
  if set.shadow == m then set.shadow = nil
  else for i, n in ipairs(set.normals) do if n == m then table.remove(set.normals, i); break end end end
  self.held = { m = m, from = self.k }
  self.st.dirty = true
end
function S:unhold()
  local h = self.held
  if not h then return end
  self.held = nil
  local set = self:set(h.from)
  local C0 = C()
  if h.m.shadow and not h.m.purified then
    if not set.shadow then set.shadow = h.m else C0.toBox(self.st, h.m) end
  elseif #set.normals < C0.RING then set.normals[#set.normals + 1] = h.m
  else C0.toBox(self.st, h.m) end
  self.st.dirty = true
end
function S:put(stop)
  local h = self.held
  local set = self:set()
  local isSh = h.m.shadow and not h.m.purified
  if stop.mid and isSh then
    if set.shadow then local old = set.shadow; set.shadow = h.m; self.held = { m = old, from = self.k } else set.shadow = h.m; self.held = nil end
  elseif stop.ring and not isSh then
    local cur = set.normals[stop.ring]
    if cur then set.normals[stop.ring] = h.m; self.held = { m = cur, from = self.k }
    elseif #set.normals < C().RING then set.normals[#set.normals + 1] = h.m; self.held = nil end
  else self:sfx("cancel"); return end
  self:sfx("decide")
  M.stats.placed = M.stats.placed + 1
  C().stats.placed = C().stats.placed + 1
  self.st.dirty = true
end

-- ---- the PC picker (the PC box screen's windows; the box's members and, with Z, the party) ----
function S:openPick()
  self:sfx("decide")
  self:go(function() self.mode = "pick"; self.pk = { box = 1, cur = 1, party = false }; M.stats.pick = M.stats.pick + 1 end)
end
function S:pickList()
  local pk = self.pk
  if pk.party then return self.st.party or {}, 6 end
  self.st.boxes = self.st.boxes or {}
  self.st.boxes[pk.box] = self.st.boxes[pk.box] or { mons = {} }
  self.st.boxes[pk.box].mons = self.st.boxes[pk.box].mons or {}
  return self.st.boxes[pk.box].mons, 30
end
function S:pickKey(A, B, Z, up, dn, lf, rt)
  local pk = self.pk
  local list, n = self:pickList()
  local cols = pk.party and 1 or 6
  if Z then pk.party = not pk.party; pk.cur = 1; self:sfx("decide")
  elseif up then pk.cur = (pk.cur - 1 - cols) % n + 1; self:sfx("cursor")
  elseif dn then pk.cur = (pk.cur - 1 + cols) % n + 1; self:sfx("cursor")
  elseif lf then if pk.party then pk.cur = (pk.cur - 2) % n + 1 elseif pk.cur % 6 == 1 then pk.box = (pk.box - 2) % 8 + 1 else pk.cur = pk.cur - 1 end; self:sfx("cursor")
  elseif rt then if pk.party then pk.cur = pk.cur % n + 1 elseif pk.cur % 6 == 0 then pk.box = pk.box % 8 + 1 else pk.cur = pk.cur + 1 end; self:sfx("cursor")
  elseif B then self:sfx("cancel"); self:go(function() self.mode = "edit" end)
  elseif A then
    local m = list[pk.cur]
    if self.held and not m then -- put the held member back in the PC (the withdraw)
      if pk.party then if #self.st.party < 6 then self.st.party[#self.st.party + 1] = self.held.m; self.held = nil end
      else list[pk.cur] = self.held.m; self.held = nil end
      self:sfx("decide"); self.st.dirty = true
    elseif m and not self.held then -- pick a member up (the deposit starts)
      if pk.party then
        if #self.st.party <= 1 then self.toast = { text = self:msg(15331, "That's your last POKeMON!"), t = 2 }; return end
        table.remove(self.st.party, pk.cur)
      else list[pk.cur] = nil end
      self.held = { m = m, from = self.k }
      self:sfx("decide")
      self.st.dirty = true
      self:go(function() self.mode = "edit"; self.cur = 1 end)
    end
  end
end

-- ---- the ceremony ----
function S:ceremony()
  local set = self:set()
  if #set.normals == 0 then self.toast = { text = self:fill(M.TXT.ring, set.shadow and set.shadow.name), t = 3 }; return end
  local ok, cer = pcall(require("src.xd.Xd36Ceremony").new, self, set)
  if ok and cer then
    self.cer = cer
    M.stats.cer = M.stats.cer + 1
  else
    C().purify(self.st, self.k)
  end
end
function S:ceremonyDone()
  self.cer = nil
  local set = self:set()
  local m = set.shadow
  local inParty = #(self.st.party or {}) < 6
  C().purify(self.st, self.k)
  if m and not inParty then self.toast = { text = self:fill(M.TXT.toPc, m.name), t = 3 } end
  self:song(M.SONG)
  self.fade = 1
end

-- ---- drawing ----
local function tx(self, s, x, y, ox, oy, sc, col, align, w)
  local ui = self.ui
  if not ui then return end
  s = tostring(s or "")
  local k = sc or 0.9
  local xx = x
  if align and w then
    local tw = ui.g:textWidth(0, s) * k
    if align == "center" then xx = x + (w - tw) / 2 elseif align == "right" then xx = x + w - tw end
  end
  ui.g:text(0, s, ox + xx * self.s, oy + y * self.s, { scale = k * self.s, color = col or { 1, 1, 1, 1 } })
end

function S:drawStrip(ox, oy, s, a)
  local doc = self.doc
  if not doc then return end
  local P = require("src.xd.Xd27Pc")
  local strip = P.list(doc, M.WIN.strip) or {}
  local Wm = W()
  -- the digits (the chosen SET's in the box, the rest grey) and each used SET's two small bars
  local di = 0
  for _, e in ipairs(strip) do
    local p = e.part ~= 0 and doc.parts[e.part]
    if p and p.tex == 6106 then
      di = di + 1
      local on = di == self.k
      if not on then Wm.drawPart(self.f, doc, e.part, e.x, e.y, e.w, e.h, { 160, 160, 160, 150 * a }, ox, oy, s) end
      local set = self:set(di)
      if (set.shadow or #set.normals > 0) and not on then
        local bx = e.x - 13
        local fr = M.tempoFrac(C().tempo(set, self.ch.eff))
        love.graphics.setColor(0.15, 0.3, 0.9, a); love.graphics.rectangle("fill", ox + bx * s, oy + 103 * s, 45 * fr * s, 4 * s)
        local hc = M.heartCells(set.shadow)
        for c = 1, 5 do love.graphics.setColor(c <= hc and 0.6 or 0.3, c <= hc and 0.2 or 0.3, c <= hc and 0.9 or 0.3, a); love.graphics.rectangle("fill", ox + (bx + (c - 1) * 9) * s, oy + 112 * s, 8 * s, 4 * s) end
      end
    end
  end
  -- the SET box (0x71) over the chosen digit
  local box = P.list(doc, M.WIN.box) or {}
  local dx = (M.DIGIT_X[self.k] or 45) - 45
  for _, e in ipairs(box) do
    local p = e.part ~= 0 and doc.parts[e.part]
    if p and p.ttype == 0x12 and p.tex ~= 0 and p.tex ~= 6106 then Wm.drawPart(self.f, doc, e.part, e.x + dx, e.y, e.w, e.h, { 255, 255, 255, 255 * a }, ox, oy, s) end
  end
  local dig = strip[self.k]
  for _, e in ipairs(strip) do local p = e.part ~= 0 and doc.parts[e.part]; if p and p.tex == 6106 then if dig == nil then dig = e end end end
  local n = 0
  for _, e in ipairs(strip) do local p = e.part ~= 0 and doc.parts[e.part]; if p and p.tex == 6106 then n = n + 1; if n == self.k then dig = e end end end
  if dig then Wm.drawPart(self.f, doc, dig.part, dig.x, dig.y, dig.w, dig.h, { 255, 255, 255, 255 * a }, ox, oy, s) end
  local set = self:set()
  tx(self, self:msg(M.TXT.set, "SET"), 29 + dx, 49, ox, oy, 0.62, { 1, 1, 1, a }, "center", 56)
  tx(self, self:msg(M.TXT.tempo, "TEMPO"), 26 + dx, 99, ox, oy, 0.62, { 1, 1, 1, a }, "center", 60)
  tx(self, self:msg(M.TXT.purify, "PURIFY"), 24 + dx, 121, ox, oy, 0.62, { 1, 1, 1, a }, "center", 64)
  local fr = M.tempoFrac(C().tempo(set, self.ch.eff))
  love.graphics.setColor(0.12, 0.25, 0.85, a); love.graphics.rectangle("fill", ox + (33 + dx) * s, oy + 117 * s, 45 * fr * s, 4 * s)
  local hc = M.heartCells(set.shadow)
  for c = 1, 5 do love.graphics.setColor(c <= hc and 0.55 or 0.35, c <= hc and 0.15 or 0.35, c <= hc and 0.85 or 0.4, a); love.graphics.rectangle("fill", ox + (32 + dx + (c - 1) * 9.5) * s, oy + 139 * s, 8 * s, 5 * s) end
  love.graphics.setColor(1, 1, 1, 1)
end

-- the command / member window: window 0x35's nine-slice grown to n rows (RECONSTRUCTED place: Dolphin 415 .. 585 x 105 .. 214)
function S:drawRows(labels, sel, x, y, ox, oy, s, prompt)
  local doc = self.doc
  local Wm = W()
  local w, rowH = 170, 33
  local h = 18 + rowH * #labels
  local g = love.graphics
  local p = doc and doc.parts
  if p and p[100] and p[105] then
    local function part(id, px, py, pw, ph) Wm.drawPart(self.f, doc, id, px, py, pw, ph, { 255, 255, 255, 255 }, ox, oy, s) end
    part(105, x, y, 32, 12); part(105, x + w, y, -32, 12); part(102, x + 32, y, w - 64, 12)
    part(104, x, y + 12, 32, h - 24); part(104, x + w, y + 12, -32, h - 24); part(100, x + 32, y + 12, w - 64, h - 24)
    part(103, x, y + h - 12, 32, 12); part(103, x + w, y + h - 12, -32, 12); part(101, x + 32, y + h - 12, w - 64, 12)
  else
    H().frame(s, ox + x * s, oy + y * s, w * s, h * s, 10)
  end
  for i, l in ipairs(labels) do
    local ry = y + 9 + (i - 1) * rowH
    if i == sel then
      if not (Wm.drawCapsule and Wm.drawCapsule(self.f, doc, 189, x + 20, ry, w - 40, 255, true, self.t, ox, oy, s)) then
        g.setColor(0.85, 0.85, 0.85, 1); g.setLineWidth(1.5 * s); g.rectangle("line", ox + (x + 20) * s, oy + ry * s, (w - 40) * s, 28 * s, 14 * s, 14 * s); g.setLineWidth(1)
      end
      pcall(require("src.xd.Xd10Menu").cursor, self.ui, ox + (x + 24) * s, oy + (ry + 5) * s, 18 * s)
    end
    tx(self, l, x + 52, ry + 4, ox, oy, 1.0, { 1, 1, 1, 1 })
  end
  self.rowRects = { x = x, y = y + 9, w = w, h = rowH, n = #labels }
  if prompt then self:talkBox(prompt, ox, oy, s) end
end

-- the chamber's message box: one line at the bottom left (Dolphin: 10 .. 384 x 424 .. 452 of 640 x 480)
M.TALK = { 10, 422, 374, 32 }
M.TALK_DY = 36 -- RECONSTRUCTED (Dolphin): the chamber's message box sits lower than the field's (window 0x52 at y 303)
function S:talkBox(text, ox, oy, s)
  local lines0 = {}
  for l in (tostring(text or "") .. "\n"):gmatch("(.-)\n") do if l ~= "" then lines0[#lines0 + 1] = l end end
  if self.ui then -- xd36c2: XD's own talk window 0x52 (Xd24Msg: the frame shape, the font, the arrow), two lines
    local okT, drawn = pcall(require("src.xd.Xd24Msg").drawTalk, self.ui, { pages = { lines0 }, page = 1, shown = 9999 }, ox, oy + M.TALK_DY * s, s, { arrow = true })
    if okT and drawn then return end
  end
  return self:talkBox1(text, ox, oy, s)
end
function S:talkBox1(text, ox, oy, s)
  local g = love.graphics
  local x, y, w, h = M.TALK[1], M.TALK[2], M.TALK[3], M.TALK[4]
  local lines = {}
  for l in (tostring(text or '') .. '\n'):gmatch('(.-)\n') do if l ~= '' then lines[#lines + 1] = l end end
  h = math.max(h, 10 + 22 * #lines)
  y = M.TALK[2] + M.TALK[4] - h
  g.setColor(0.55, 0.55, 0.58, 0.95); g.rectangle('fill', ox + x * s, oy + y * s, w * s, h * s, 6 * s, 6 * s)
  g.setColor(0.08, 0.08, 0.1, 0.95); g.rectangle('fill', ox + (x + 3) * s, oy + (y + 3) * s, (w - 6) * s, (h - 6) * s, 5 * s, 5 * s)
  for i, l in ipairs(lines) do tx(self, l, x + 14, y + 6 + (i - 1) * 22, ox, oy, 0.9, { 1, 1, 1, 1 }) end
  g.setColor(1, 1, 1, 1)
end
function S:drawQuestion(ox, oy, s)
  local q = self.ques
  if not q then return end
  self:talkBox(self:msg(q.id, ""), ox, oy, s)
  self.yn = self.yn or {}
  local okY = pcall(H().yesNo, self.ui, self.f, q.yes, ox, oy, s, self.yn)
  if not okY then self:drawRows({ "YES", "NO" }, q.yes and 1 or 2, 450, 192, ox, oy, s) end
end

-- the hologram's own sparkles: battle sequences wzx_relive_01 / _02 / _03 (events 0xF0 / 0xF3 / 0xEF: particle banks
-- x540 .. x542 - the notes and stars round the stage). xd36c3: their caller is read (0x80088608): one per variant
M.AMB = { "wzx_relive_01", "wzx_relive_02", "wzx_relive_03" }
function S:ambient(dt)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  -- xd36c3: ONE event from code - the variant's (M.VARIANTS: 0xF0 / 0xF3 / 0xEF), at the stage's origin; r1 / r2 played all three
  local vi = M.lastVariant or 3
  local V = M.VARIANTS[vi] or M.VARIANTS[3]
  if self.ambV ~= vi then self.amb, self.ambV = nil, vi end
  if self.amb == nil then
    self.amb = {}
    local okD, D = pcall(SP.data, self.f)
    pcall(function() require("src.xd.Xd17Battle").install() end)
    local set = self:set()
    local names = (M.AMB_ALL and M.AMB) or ((V.needShadow and not (set and set.shadow)) and {} or { V.event })
    -- xd36c5: the Shadow POKeMON's aura from code: 0x80089B64 plays battle event 0x25 (0x87 when 0x8013FDA4(mon, 0x3E) - flag
    -- not read: 0x25 always) on the member when it is a Shadow POKeMON (0x8014AEB8) and the SET is not ready (0x8028D7F4)
    -- through 0x801D0298(h, event, 4, 0) - the battle's own aura sequence (FORMATS "Shadow events": 0x8021D11C).
    if M.AURA_EVENT and set and set.shadow and set.shadow.shadow and not set.shadow.purified and not M.ready(set) then
      -- xd36c6: 0x8013FDA4(mon, 0x3E) = status 0x3E = REVERSE MODE (0x8013CE9C kind 0xC8 -> 0x8014AB1C: the Shadow record's state) -> event 0x87
      local aid = okD and D and D.names and D.names[set.shadow.reverse7 and M.AURA_REVERSE or M.AURA_EVENT]
      if aid then self.amb[#self.amb + 1] = { id = aid, aura = true } end
    end
    for _, nm in ipairs(names) do
      local id = okD and D and D.names and D.names[nm]
      if id then self.amb[#self.amb + 1] = { id = id } end
    end
  end
  for _, e in ipairs(self.amb) do
    if not e.s or not e.alive then
      e.app = { f = self.f, t = 0 }
      e.a = { x = 0, y = 0, z = 0, facing = 0 } -- xd36c3: 0x801D1E8C / 0x801D1E1C: place and turn 0
      if e.aura then -- xd36c5: on the Shadow POKeMON (its attach node on the axis, y MID_Y) with its model
        local set = self:set(); local mon = set and set.shadow and M.mon(self.f, set.shadow.species)
        e.a.y = M.MID_Y
        if mon then e.a.archive, e.a.m, e.a.clip, e.a.frame = mon.archive, mon.m, mon.clip, mon.frame end
      end
      local ok, s = pcall(SP.new, e.app, e.id, e.a)
      e.s, e.t, e.alive = ok and s or nil, 0, ok and s ~= nil
    end
    if e.s and e.alive and not e.aura and M.AMB_TURN then e.a.facing = (self.cer and self._x36face) or M.spinFor(vi, self.t or 0) end -- xd36c18 (spinFor) xd36c16: the variant's event turns with the stage (see M.AMB_TURN)
    if e.s and e.alive then
      e.t = e.t + dt; e.app.t = e.t
      local ok, al = pcall(SP.update, e.app, e.s)
      e.alive = ok and al and e.t < 20 or false
    end
  end
end
-- xd36c10: the aura sequence rides the Shadow POKeMON, which the chamber draws at its member size (0x80089918's scale, 2.8
-- for TEDDIURSA): the generator places and sizes follow that scale (the game's handler scale 0x801D1DAC; Dolphin's flames
-- cover the body - port r9: a small cluster at its feet). Cam36Battle.jointWorld knows no scale: wrapped for this draw only.
M.AURA_SCALE = true
M.AMB_GENSCALE = tonumber(os.getenv and os.getenv("XD36AMBK") or "") or 2.5 -- xd36c12: the motes' / notes' size factor, fitted by eye (kit chamber1 out/c12j_sbs_rotate3.png; 1 = r11's tiny motes; 2 with the spread scaled too pushed them up the wall: c12i)
M.AMB_TURN = not (os.getenv and os.getenv("XD36AMBTURN") == "0") -- xd36c16: the notes / stars event turns with the stage (screen: M.spin(t); ceremony: the frozen turn S._x36face). Seen: kit chamber1 out/c16a_notes.png (+660: the big notes at the ring front-right as Dolphin c3; r15 had them small at the back left). RECONSTRUCTED (NOTES r3 read 0x801D1E1C as turn 0 at the spawn - the handle's later turn with the stage not read). XD36AMBTURN=0 = r15
M.AURA_GENCLS = true -- xd36c12: the generators at the size class's scale (0x801D42C4), the joints at the member's
function S:drawAmbient(vp, ox, oy, w, h, L)
  local SP = require("src.colosseum.battle.fx.SeqPlayer1")
  local CB = require("src.colosseum.battle.Cam36Battle")
  local jw = CB.jointWorld
  for _, e in ipairs(self.amb or {}) do
    local k = 1
    if e.aura and e.s and e.alive and M.AURA_SCALE then
      local set = self:set(); local mon = set and set.shadow and M.mon(self.f, set.shadow.species)
      k = mon and mon.scale36 or 1
      if mon then e.a.facing, e.a.frame, e.a.clip = mon.facing or 0, mon.frame, mon.clip end
      e.app.fx1seqs = e.app.fx1seqs or {}; e.s.genScale = k -- SeqPlayer1.genScale: the sizes and offsets
      if M.AURA_GENCLS and mon then local okS, ks = pcall(function() local X = require("src.xd.Xd37Fx"); return X.scaleFor({ f = self.f }, { a = mon }) end); e.s.genScale = okS and ks or 1; e.s.genSizeScale = k end -- xd36c12: (sizes x the member's scale, RECONSTRUCTED by eye vs Dolphin f0..f3) 0x801D42C4 (the generators' scale) = CLS[handle +0x50] only - the handle's 2.8 (0x801D1DAC) is not read: flames at battle size on the scaled body's joints (r11's large cloud)
      if k ~= 1 then
        CB.jointWorld = function(a, j)
          local p = jw(a, j)
          if p and a == e.a then p = { a.x + (p[1] - a.x) * k, a.y + (p[2] - a.y) * k, a.z + (p[3] - a.z) * k } end
          return p
        end
      end
    end
    if not e.aura and e.s and M.AMB_GENSCALE and M.AMB_GENSCALE ~= 1 then e.app.fx1seqs = e.app.fx1seqs or {}; e.s.genSizeScale = M.AMB_GENSCALE end
    if not e.aura and e.s then for _, se in ipairs(e.s.systems or {}) do if se.sys then se.sys.full13 = nil end end end -- xd40b15: the motes keep the size fitted by eye (AMB_GENSCALE 2.5 at half size = 1.25 at Xd18Ptcl.FULL15's full size) -- xd36c12: the variant's event (motes / notes): sizes only, as the aura's (RECONSTRUCTED by eye vs Dolphin f0..f3: its handle's size class is not read)
    if e.s and e.alive then
      e.app.vp = vp -- xd36c6: SeqPlayer1.P.draw reads the depth from app.vp (without it every particle failed: XD-BFX)
      e.app.project = function(_, _, _, px, py, pz)
        local cx = vp[1] * px + vp[2] * py + vp[3] * pz + vp[4]
        local cy = vp[5] * px + vp[6] * py + vp[7] * pz + vp[8]
        local cw = vp[13] * px + vp[14] * py + vp[15] * pz + vp[16]
        if cw <= 0.001 then return nil end
        return ox + (cx / cw * 0.5 + 0.5) * w, oy + (0.5 - cy / cw * 0.5) * h, cw -- xd36c6: the depth (SeqPlayer1's sort)
      end
      love.graphics.push("all")
      pcall(SP.draw, e.app, e.s, L, { s = 1, ox = 0, oy = 0 })
      love.graphics.pop()
    end
    CB.jointWorld = jw
  end
end

function S:drawHolo(L, ox, oy, s, a)
  local w, h = math.max(32, math.floor(640 * s)), math.max(32, math.floor(480 * s))
  local opts = { set = self:set(), time = self.t, frame = self.t * 30, camFrame = 0 }
  for _, e in ipairs(self.amb or {}) do -- xd36c5: the aura sequence's colour commands on the Shadow POKeMON (as the ceremony's)
    if e.aura and e.s and e.alive then local ok, _, tints = pcall(require("src.colosseum.battle.fx.SeqPlayer1").colours, { e.s }); if ok and tints then opts.tint = tints[e.a] end end
  end
  if M.AMB_ON ~= false then opts.layer2Extra = function(vp2) self:drawAmbient(vp2, 0, 0, w, h, L) end end -- xd36c10: drawn into layer 2
  local cv, vp = M.renderHolo(self.f, w, h, opts)
  love.graphics.setColor(1, 1, 1, a)
  love.graphics.draw(cv, ox, oy)
  if vp and M.AMB_ON ~= false and not opts._layer2Extra then self:drawAmbient(vp, ox, oy, w, h, L) end
end

function S:drawEdit(L, ox, oy, s, a)
  local g = love.graphics
  local f, doc = self.f, self.doc
  local w, h = math.max(32, math.floor(640 * s)), math.max(32, math.floor(480 * s))
  local bg = M.renderCsr(f, w, h)
  g.setColor(1, 1, 1, a); g.draw(bg, ox, oy)
  if not doc then return end
  local P = require("src.xd.Xd27Pc")
  local list = P.list(doc, M.WIN.edit) or {}
  P.static(f, doc, list, ox, oy, s, { [305] = true, [306] = true, [307] = true, [309] = true }, 255 * a)
  local set = self:set()
  local C0 = C()
  -- the TEMPO wedge (parts 305 / 306 cut to the TEMPO) and the words
  local fr = M.tempoFrac(C0.tempo(set, self.ch.eff))
  for _, e in ipairs(list) do
    if (e.part == 305 or e.part == 306) and fr > 0 then
      g.setScissor(ox + e.x * s, oy + e.y * s, math.max(1, e.w * fr * s), e.h * s)
      W().drawPart(f, doc, e.part, e.x, e.y, e.w, e.h, { 40, 60, 255, 255 * a }, ox, oy, s)
      g.setScissor()
    end
  end
  tx(self, self:msg(M.TXT.arrange, "SET ARRANGEMENT"), 28, 163, ox, oy, 0.95, { 1, 1, 1, a }, "center", 190)
  tx(self, (self:msg(M.TXT.setN, "SET"):gsub("%s*$", "")) .. " " .. self.k, 44, 241, ox, oy, 0.95, { 1, 1, 1, a })
  tx(self, self:msg(M.TXT.tempo, "TEMPO"), 44, 264, ox, oy, 0.72, { 1, 1, 1, a })
  tx(self, self:msg(M.TXT.pc, "PC/PARTY POKeMON"), 206, 419, ox, oy, 0.95, { 1, 1, 1, a }, "center", 247)
  tx(self, self:msg(M.TXT.back, "BACK"), 531, 419, ox, oy, 0.95, { 1, 1, 1, a }, "center", 57)
  -- the Shadow POKeMON's panel: name, Lv, heart cells, types, FLOW
  local sh = set.shadow
  if sh then
    tx(self, sh.name or "?", 461, 236, ox, oy, 0.72, { 1, 1, 1, a })
    tx(self, self:msg(M.TXT.lv, "Lv"):gsub("%s*$", ""), 554, 236, ox, oy, 0.72, { 1, 1, 1, a })
    tx(self, tostring(sh.level or ""), 578, 236, ox, oy, 0.72, { 1, 1, 1, a })
    local hc = M.heartCells(sh)
    for c = 1, 5 do g.setColor(c <= hc and 0.55 or 0.25, c <= hc and 0.12 or 0.25, c <= hc and 0.8 or 0.3, a); g.rectangle("fill", ox + (465 + (c - 1) * 26) * s, oy + 256 * s, 24 * s, 11 * s) end
    local types = C0.typesOf and C0.typesOf(sh)
    if types and self.ui then for i = 1, 2 do local t = types[i]; if t ~= nil and not (i == 2 and t == types[1]) then pcall(require("src.xd.Xd11Summary").typeTag, self.ui, t, ox + (493 + (i - 1) * 0 - (types[2] and types[2] ~= types[1] and 37 or 0) + (i - 1) * 74) * s, oy + 273 * s, 70 * s, 18 * s) end end end
  end
  tx(self, self:msg(M.TXT.flow, "FLOW"), 493, 293, ox, oy, 0.72, { 1, 1, 1, a })
  local flows = sh and C0.typesOf and C0.flows(set, self.ch.eff, C0.typesOf)
  for _, e in ipairs(list) do
    if e.part == 307 or e.part == 309 then
      local lit = flows or (e.part == 307 and fr > 0 and (e.x - 462) / 110 < fr)
      W().drawPart(f, doc, e.part, e.x, e.y, e.w, e.h, lit and { 60, 120, 255, 255 * a } or { 60, 60, 70, 255 * a }, ox, oy, s)
    end
  end
  -- the nodes, the links, the faces
  local nodes = M.nodes(#set.normals, self.held ~= nil)
  local function X(v) return ox + v * s end
  local function Y(v) return oy + v * s end
  g.setColor(0.75, 0.95, 1, 0.9 * a); g.setLineWidth(2 * s); g.circle("line", X(M.NODE_C[1]), Y(M.NODE_C[2]), M.NODE_R * s); g.setLineWidth(1)
  local ring = {}
  for _, n in ipairs(nodes) do if n.ring then ring[#ring + 1] = n end end
  local eff = self.ch.eff
  for i, n in ipairs(ring) do
    local m1, m2 = set.normals[i], set.normals[i % #ring + 1]
    if m1 and m2 and #ring > 1 then
      local lvl = C0.level(eff(m1, m2))
      g.setColor(lvl == 2 and 0.5 or 0.85, lvl == 2 and 0.85 or 0.9, 1, a); g.setLineWidth((1 + lvl * 1.5) * s)
      local n2 = ring[i % #ring + 1]
      if #ring == 2 then g.line(X(n.x), Y(n.y), X(n2.x), Y(n2.y)) else g.line(X(n.x), Y(n.y), X(n2.x), Y(n2.y)) end
      g.setLineWidth(1)
    end
  end
  if sh and #set.normals > 0 then
    local fi = math.min(set.face or 1, #set.normals)
    local fn = ring[fi]
    if fn then local lvl = C0.level(eff(sh, set.normals[fi])); g.setColor(0.7, 0.85, 1, a); g.setLineWidth((1.5 + lvl) * s); g.line(X(M.NODE_C[1]), Y(M.NODE_C[2]), X(fn.x), Y(fn.y)); g.setLineWidth(1) end
  end
  local faceOf = function(m, cx, cy, r, tint)
    -- xd36c2: the game's SET ARRANGEMENT shows each member as its small 3D model (Dolphin: EEVEE / TEDDIURSA whole, posed),
    -- not the battle face: the summary viewer's live model (Xd11Summary.drawModel) at the node's size
    self.iconBags = self.iconBags or {}
    local bag = self.iconBags[m.species] or { f = f }
    self.iconBags[m.species] = bag
    local okM, drawn = pcall(M.icon, f, m, cx, cy, r * 1.25, self.t)
    if okM and drawn then if tint then g.setColor(tint[1], tint[2], tint[3], 0.35 * a); g.setBlendMode("add"); g.circle("fill", cx, cy, r); g.setBlendMode("alpha") end; return end
    local okF, img = pcall(require("src.xd.XdBattleHud").face, { f = f, _faces8 = self.faces or {} }, m.species, m)
    self.faces = self.faces or {}
    if not (okF and img) then return end
    local iw = math.min(img:getWidth(), img:getHeight())
    if img:getWidth() == img:getHeight() and iw >= 84 then iw = iw / 2 end
    if tint then g.setColor(tint[1], tint[2], tint[3], a) else g.setColor(1, 1, 1, a) end
    g.draw(img, g.newQuad(0, 0, iw, iw, img:getWidth(), img:getHeight()), cx - r, cy - r, 0, 2 * r / iw, 2 * r / iw)
  end
  for _, n in ipairs(nodes) do
    local m = n.mid and sh or (n.ring and set.normals[n.ring])
    W().drawPart(f, doc, 660, n.x - 37, n.y - 37, 74, 74, { 255, 255, 255, 255 * a }, ox, oy, s)
    if m then
      faceOf(m, X(n.x), Y(n.y), 22 * s, (m.shadow and not m.purified) and { 0.65, 0.35, 1 } or nil)
      if n.ring and self.ui then
        local t = C0.typesOf and C0.typesOf(m)
        if t then pcall(require("src.xd.Xd11Summary").typeTag, self.ui, t[1], X(n.x + 42), Y(n.y - 22), 70 * s, 18 * s) end
      end
    elseif n.ring then tx(self, "?", n.x - 6, n.y - 12, ox, oy, 1.1, { 1, 1, 1, a }) end
  end
  -- the cursor (the catch cursor's ring + its arrow, parts 533 / 532) and the held member
  local stp = self:stops()[self.cur]
  if stp and not self.ques then
    local cx, cy = stp.x, stp.y
    if stp.btn then cx = stp.btn == "pc" and 186 or 517; cy = 428 end
    W().drawPart(f, doc, 533, cx - 37, cy - 37, 74, 74, { 255, 255, 255, 255 * a }, ox, oy, s)
    W().drawPart(f, doc, 532, cx - 42, cy - 10, 20, 20, { 255, 255, 255, 255 * a }, ox, oy, s)
    if self.held then faceOf(self.held.m, X(cx + 14), Y(cy - 24), 16 * s) end
  end
  if self.mm then local mi = {}; for _, it in ipairs(self:memberItems()) do mi[#mi + 1] = it.label end; self:drawRows(mi, self.mm.sel, 415, 105, ox, oy, s, self:fill(M.TXT.what, self.mm.m.name)) end
end

function S:drawPick(L, ox, oy, s, a)
  local P = require("src.xd.Xd27Pc")
  local f = self.f
  local g = love.graphics
  g.setColor(0.05, 0.02, 0.03, a); g.rectangle("fill", ox, oy, 640 * s, 480 * s)
  local ui = self.ui
  local pk = self.pk
  local face = function(m, cx, cy, r)
    local okF, img = pcall(require("src.xd.XdBattleHud").face, { f = f, _faces8 = self.faces or {} }, m.species, m)
    if not (okF and img) then return end
    local iw = math.min(img:getWidth(), img:getHeight())
    if img:getWidth() == img:getHeight() and iw >= 84 then iw = iw / 2 end
    g.setColor(1, 1, 1, 1)
    g.draw(img, g.newQuad(0, 0, iw, iw, img:getWidth(), img:getHeight()), cx - r, cy - r, 0, 2 * r / iw, 2 * r / iw)
  end
  pcall(P.main, f, ox, oy, s)
  local list = self:pickList()
  if pk.party then pcall(P.party, ui, f, ox, oy, s, { party = self.st.party, cur = pk.cur, face = face, label = H().label(f, 15330, "Party POKeMON") })
  else pcall(P.box, ui, f, ox, oy, s, { box = pk.box, name = ("BOX %d"):format(pk.box), mons = list, cur = pk.cur, face = face, heldFace = self.held and self.held.m }) end
  tx(self, (self:msg(M.TXT.setN, "SET"):gsub("%s*$", "")) .. " " .. self.k, 520, 421, ox, oy, 0.85, { 1, 1, 1, a }, "center", 80)
end

function S:draw(L)
  local g = love.graphics
  local ox, oy, s = H().view(L)
  self.s = s
  g.setColor(0, 0, 0, 1); g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
  if self.cer then self.cer:draw(L, ox, oy, s); return end
  local a = 1
  if self.mode == "holo" or self.mode == "cmd" then
    self:drawHolo(L, ox, oy, s, a)
    self:drawStrip(ox, oy, s, a)
    if self.mode == "cmd" then local it = self:items(); self:drawRows({ it[1].label, it[2].label, it[3].label }, self.sel, 415, 105, ox, oy, s) end
  elseif self.mode == "edit" then
    self:drawEdit(L, ox, oy, s, a)
    self:drawStrip(ox, oy, s, a)
  elseif self.mode == "pick" then
    self:drawPick(L, ox, oy, s, a)
  end
  self:drawQuestion(ox, oy, s)
  if self.toast then self:talkBox(self.toast.text, ox, oy, s) end
  if self.fade > 0 then g.setColor(0, 0, 0, self.fade); g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h) end
  if self.sum38 then local S38 = require("src.xd.Xd38Summary"); pcall(S38.overlayDraw, self.sum38, L); if S38.overlayDone(self.sum38) then self.sum38 = nil end end -- xd36c2 (xd38m)
  g.setColor(1, 1, 1, 1)
end

function S:touch(x, y)
  local L = self.lastL
  if not L then return self:press("return") end
  local ox, oy, s = H().view(L)
  local gx, gy = (x - ox) / s, (y - oy) / s
  if self.ques then return self:press(gy < 240 and "up" or "return") end
  if self.mode == "holo" then
    for k, dx in ipairs(M.DIGIT_X) do if gy < 120 and math.abs(gx - (dx + 11)) < 30 then if k == self.k then return self:press("return") end; self.k = k; return true end end
    return self:press("return")
  elseif self.mode == "cmd" or (self.mode == "edit" and self.mm) then
    local r = self.rowRects
    if r and gx >= r.x and gx <= r.x + r.w and gy >= r.y and gy <= r.y + r.h * r.n then
      local i = math.floor((gy - r.y) / r.h) + 1
      local cur = self.mode == "cmd" and self.sel or self.mm.sel
      if i == cur then return self:press("return") end
      if self.mode == "cmd" then self.sel = i else self.mm.sel = i end
      return true
    end
    return self:press("escape")
  elseif self.mode == "edit" then
    for i, st in ipairs(self:stops()) do
      local cx, cy = st.x, st.y
      if st.btn then cx = st.btn == "pc" and 305 or 558 end
      if math.abs(gx - cx) < (st.btn and 120 or 40) and math.abs(gy - cy) < 30 then
        if self.cur == i then return self:press("return") end
        self.cur = i; return true
      end
    end
    if gy < 130 then return self:press(gx < 320 and "q" or "e") end
  elseif self.mode == "pick" then
    if gy > 400 and gx < 260 then return self:press("c") end
    if gy > 400 and gx > 480 then return self:press("escape") end
    return self:press("return")
  end
  return true
end

return M
