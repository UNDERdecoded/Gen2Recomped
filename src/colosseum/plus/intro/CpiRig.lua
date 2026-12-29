-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM+ OPENING CINEMATIC (cpintro9): THE CUSTOM ANIMATION LAYER. The user (2026-12-26): "Add custom animations to
-- make the cutscenes more detailed and actiony like a live action anime". The disc's battle / field models keep their own
-- clips; this module poses their bones ON TOP of a clip at run time (original motion data in code, nothing from the disc):
--   * a RIG per model, found from the rest skeleton (no names on the disc's joints): the head, the spine pivot (the head's
--     ancestor nearest mid-body), and the limb branches off that chain - legs (tips low), tail (tip far behind), arms (the
--     rest, left / right by side). Model space: +y up, +z the way the model faces (CpiCam.model), its right hand at -x.
--   * world-space OPS after the clip's pose: bend (turn a subtree about an axis through its joint), aim (turn a limb so its
--     root -> tip points along a direction), whip (a travelling wave down a chain: tails), rise / crouch handled by the shot.
--     Ops are model-space and axis-semantic, so they work whatever each joint's local axes are.
--   * CLIP CROSSFADE: when a shot switches clip, the old clip's channels are blended out over spec.blend seconds (default
--     0.22) inside the skeleton's chanHook, so motions don't snap.
-- Op list on an actor spec: spec.fx = { { "bend", part, ang, axis }, { "aim", part, dir, w }, { "whip", part, ang, phase,
-- axis } ... }. part = "spine" | "head" | "armL" | "armR" | "legFL" ... | "tail" | joint number.
-- Original code. -- cpintro9

local M = {}
local sqrt, sin, cos, acos, abs, max, min = math.sqrt, math.sin, math.cos, math.acos, math.abs, math.max, math.min
M.stats = { rigs = 0, ops = 0, blends = 0 }

local function v3(w) return { w[4], w[8], w[12] } end

-- cpintro10: QUADRUPEDS. The head-chain rig above takes the highest joint as the head - on the beasts that is a crest /
-- ribbon tip (Entei 65, Suicune's ribbons, Raikou's mane), so the "spine" pivot sat right under it and a rear was only a
-- head toss. Here, from the legs instead (pure, same inputs + the subtree ends): the four feet (leaf joints on the ground,
-- grouped by a small common subtree), each leg's root (the highest joint whose parent's subtree is still small), front /
-- hind by depth (+z = forward). Returns nil unless four legs taller than 30 % of the height are found.
--   fore  = the subtree range(s) of the front body: the front legs' common ancestor (the chest), or - when that joint also
--           carries the hind legs - each of its child subtrees that doesn't
--   hipJ  = the two hind leg roots (the pivot of a rear / a lunge = their mid point, so the hind legs stay planted)
--   snout = the most forward joint above 45 % of the height in the front body (not in a front leg); neck = its ancestor
--           a quarter height back (the head toss pivot); tail = the branch to the rearmost joint above 20 % height
function M.quad(pos, parent, last)
  local n = #pos
  if n < 12 then return nil end
  local y0, y1 = math.huge, -math.huge
  for i = 1, n do y0 = min(y0, pos[i][2]); y1 = max(y1, pos[i][2]) end
  local H = max(1e-3, y1 - y0)
  local kids = {}
  for i = 1, n do local p = parent[i] or 0; if p > 0 then kids[p] = (kids[p] or 0) + 1 end end
  local function size(j) return last[j] - j + 1 end
  local function lca(a, b)
    local A = {}
    local q = a
    while q and q > 0 do A[q] = true; q = parent[q] end
    q = b
    while q and q > 0 and not A[q] do q = parent[q] end
    return q or 0
  end
  local function dist(a, b) local dx, dy, dz = pos[a][1] - pos[b][1], pos[a][2] - pos[b][2], pos[a][3] - pos[b][3]; return sqrt(dx * dx + dy * dy + dz * dz) end
  local cl = {}
  for i = 1, n do
    local p = pos[i]
    if not kids[i] and p[2] - y0 < H * 0.12 and not (abs(p[1]) < 0.5 and abs(p[3]) < 0.5) then
      local put = false
      for _, c in ipairs(cl) do
        local l = lca(i, c[1])
        if l > 0 and size(l) < n * 0.2 then c[#c + 1] = i; put = true; break end
      end
      if not put then cl[#cl + 1] = { i } end
    end
  end
  local legs = {}
  for _, c in ipairs(cl) do
    local t, r = c[1], c[1]
    while (parent[r] or 0) > 0 and size(parent[r]) < n * 0.2 do r = parent[r] end
    local hgt = pos[r][2] - pos[t][2]
    if hgt > H * 0.3 then
      local z = 0
      for _, k in ipairs(c) do z = z + pos[k][3] end
      legs[#legs + 1] = { h = hgt, root = r, tip = t, z = z / #c }
    end
  end
  if #legs < 4 then return nil end
  table.sort(legs, function(a, b) return a.h > b.h end)
  for k = #legs, 5, -1 do legs[k] = nil end
  table.sort(legs, function(a, b) return a.z < b.z end)
  local hind, front = { legs[1], legs[2] }, { legs[3], legs[4] }
  if (front[1].z + front[2].z) - (hind[1].z + hind[2].z) < H * 0.3 then return nil end
  local chest = lca(front[1].tip, front[2].tip)
  if chest <= 0 then return nil end
  local function inR(j, a) return j >= a and j <= last[a] end
  local function holdsHind(a) return inR(hind[1].tip, a) or inR(hind[2].tip, a) end
  local fore = {}
  if holdsHind(chest) then
    for k = chest + 1, last[chest] do if parent[k] == chest and not holdsHind(k) then fore[#fore + 1] = { k, last[k] } end end
  else fore[1] = { chest, last[chest] } end
  if #fore == 0 then return nil end
  local snout
  for _, r in ipairs(fore) do
    for j = r[1], r[2] do
      if not inR(j, front[1].root) and not inR(j, front[2].root) and pos[j][2] - y0 > H * 0.45 and (not snout or pos[j][3] > pos[snout][3]) then snout = j end
    end
  end
  local neck = snout
  if snout then
    while (parent[neck] or 0) > 0 and dist(neck, snout) < H * 0.25 do neck = parent[neck] end
  end
  -- the tail: the rearmost joint above 20 % height outside the legs, up its branch while the subtree stays small
  local tailTip
  for j = 1, n do
    local legJ = false
    for _, l in ipairs(legs) do if inR(j, l.root) then legJ = true end end
    if not legJ and pos[j][2] - y0 > H * 0.2 and (not tailTip or pos[j][3] < pos[tailTip][3]) then tailTip = j end
  end
  local tail
  if tailTip and pos[tailTip][3] < min(pos[hind[1].root][3], pos[hind[2].root][3]) - H * 0.15 then
    local r = tailTip
    while (parent[r] or 0) > 0 and size(parent[r]) < n * 0.25 do r = parent[r] end
    if dist(r, tailTip) > H * 0.25 then
      local path, q = {}, tailTip
      while q and q >= r do table.insert(path, 1, q); if q == r then break end; q = parent[q] end
      tail = { root = r, tip = tailTip, path = path, kind = "tail", side = "L", len = dist(r, tailTip), parent = parent[r] }
    end
  end
  -- cpintro11: RIBBONS and the CAPE - long single-child chains (Suicune's two streamers 56-69 / 70-83 off the hips, its
  -- mane 25-32 off the head): ribbons = chains of 8+ joints outside the legs and the front body, a pair sorted by x
  -- (L = +x); cape = the longest chain of 6+ inside the front body that runs back (tip behind its root) above mid height
  local legRoots = {}
  for _, l in ipairs(legs) do legRoots[#legRoots + 1] = l.root end
  local function inLegs(j) for _, r in ipairs(legRoots) do if inR(j, r) then return true end end; return false end
  local function inFore(j) for _, r in ipairs(fore) do if j >= r[1] and j <= r[2] then return true end end; return false end
  local ribbons, cape = {}, nil
  for _, c in ipairs(M.chains(parent, kids, n, 6)) do
    local r0, tp = c[1], c[#c]
    if not inLegs(r0) and not inFore(r0) and #c >= 8 then ribbons[#ribbons + 1] = c
    elseif inFore(r0) and not inLegs(r0) and pos[tp][3] < pos[r0][3] - H * 0.2 and pos[r0][2] - y0 > H * 0.4 and (not cape or #c > #cape) then cape = c end
  end
  table.sort(ribbons, function(a, b) return pos[a[#a]][1] > pos[b[#b]][1] end)
  local function asPart(c, side) return c and { root = c[1], tip = c[#c], path = c, kind = "ribbon", side = side, len = #c } or nil end
  -- cpchase1a: GAIT parts for the chases' gallop: each leg whole (foreA / foreB / hindA / hindB, from its root) and its
  -- lower half (foreAlow ...: from the joint midway down the root -> tip path), A / B sorted by x (A = +x side)
  local gait = {}
  local function legPart(l)
    local path, q = {}, l.tip
    while q and q > 0 do table.insert(path, 1, q); if q == l.root then break end; q = parent[q] end
    local mid = path[math.max(2, math.ceil(#path / 2))] or l.root
    return { root = l.root, tip = l.tip, path = path }, { root = mid, tip = l.tip, path = { mid, l.tip } }
  end
  local fs = { front[1], front[2] }; table.sort(fs, function(a, b) return pos[a.tip][1] > pos[b.tip][1] end)
  local hs = { hind[1], hind[2] }; table.sort(hs, function(a, b) return pos[a.tip][1] > pos[b.tip][1] end)
  gait.foreA, gait.foreAlow = legPart(fs[1]); gait.foreB, gait.foreBlow = legPart(fs[2])
  gait.hindA, gait.hindAlow = legPart(hs[1]); gait.hindB, gait.hindBlow = legPart(hs[2])
  return { fore = fore, hipJ = { hind[1].root, hind[2].root }, chest = chest, snout = snout, neck = neck, tail = tail, gait = gait, -- cpchase1a: + gait
    front = { front[1].root, front[2].root }, ribbonL = asPart(ribbons[1], "L"), ribbonR = asPart(ribbons[2], "R"), cape = asPart(cape, "C") }
end

-- cpintro11 (pure): every maximal single-child chain of at least minLen joints: starts at a joint whose parent has 2+
-- children (or none), follows the only child down to a leaf. kids[j] = child count. -> { { j1, j2, ... }, ... }
function M.chains(parent, kids, n, minLen)
  local only = {}
  for i = 1, n do local p = parent[i] or 0; if p > 0 then only[p] = (kids[p] == 1) and i or nil end end
  local out = {}
  for i = 1, n do
    local p = parent[i] or 0
    if p == 0 or (kids[p] or 0) > 1 then
      local c, q = { i }, i
      while only[q] do q = only[q]; c[#c + 1] = q end
      if not kids[q] and #c >= minLen then out[#out + 1] = c end
    end
  end
  return out
end

-- (pure) the rig from rest joint positions + parents: pos[i] = {x,y,z}, parent[i] (0 = none; parents precede children)
function M.classify(pos, parent)
  local n = #pos
  if n == 0 then return nil end
  local y0, y1 = math.huge, -math.huge
  for i = 1, n do y0 = min(y0, pos[i][2]); y1 = max(y1, pos[i][2]) end
  local H = max(1e-3, y1 - y0)
  local last = {}
  for i = n, 1, -1 do
    last[i] = last[i] or i
    local p = parent[i] or 0
    if p > 0 then last[p] = max(last[p] or p, last[i]) end
  end
  local head, hy = 1, -math.huge
  for i = 1, n do if pos[i][2] > hy then hy = pos[i][2]; head = i end end
  -- the head's ancestor chain (the spine)
  local chain, inChain = {}, {}
  local c = head
  while c and c > 0 do table.insert(chain, 1, c); inChain[c] = true; c = parent[c] end
  -- limb branches: joints whose parent is on the chain and that are not themselves on it
  local rig = { n = n, H = H, y0 = y0, head = head, last = last, chain = chain, limbs = {} }
  local zMin = math.huge
  for i = 1, n do zMin = min(zMin, pos[i][3]) end
  for i = 1, n do
    local p = parent[i] or 0
    if p > 0 and inChain[p] and not inChain[i] then
      -- the subtree's tip: the descendant farthest from the branch root
      local tip, td = i, 0
      for k = i, last[i] do
        local dx, dy, dz = pos[k][1] - pos[i][1], pos[k][2] - pos[i][2], pos[k][3] - pos[i][3]
        local d = dx * dx + dy * dy + dz * dz
        if d > td then td = d; tip = k end
      end
      td = sqrt(td)
      if td > H * 0.12 then
        -- the path root -> tip
        local path, q = {}, tip
        while q and q >= i do table.insert(path, 1, q); if q == i then break end; q = parent[q] end
        local tp = pos[tip]
        local kind
        if tp[2] - y0 < H * 0.22 and tp[3] > zMin + H * 0.05 then kind = "leg"
        elseif tp[3] < pos[i][3] - td * 0.55 then kind = "tail"
        elseif (pos[i][2] - y0) < H * 0.5 then kind = (tp[3] < pos[i][3]) and "tail" or "low" -- (a hip-level branch is no arm: Mewtwo's tail base)
        else kind = "arm" end
        local side = tp[1] >= 0 and "L" or "R"
        rig.limbs[#rig.limbs + 1] = { root = i, tip = tip, path = path, kind = kind, side = side, len = td, parent = p }
      end
    end
  end
  -- front / back legs: by the roots' depth (all level = a biped: all "B")
  local lz0, lz1 = math.huge, -math.huge
  for _, l in ipairs(rig.limbs) do if l.kind == "leg" then lz0 = min(lz0, pos[l.root][3]); lz1 = max(lz1, pos[l.root][3]) end end
  local mid = (lz0 + lz1) / 2
  for _, l in ipairs(rig.limbs) do l.front = (l.kind ~= "tail" and (lz1 - lz0) > H * 0.05 and pos[l.root][3] > mid) and "F" or "B" end
  -- the spine pivot: the chain joint nearest 45 % of the height, ABOVE every hind leg's / the tail's branch point (a bend
  -- there must not swing the legs that carry the body; a quadruped's front legs do ride with it: a rear lifts them)
  local chainIx = {}
  for k, j in ipairs(chain) do chainIx[j] = k end
  local kMin = 1
  for _, l in ipairs(rig.limbs) do
    if (l.kind == "tail" or (l.kind == "leg" and l.front == "B")) and chainIx[l.parent] then kMin = max(kMin, chainIx[l.parent] + 1) end
  end
  if kMin >= #chain then kMin = max(1, #chain - 1) end
  local spine, best = chain[kMin], math.huge
  for k = kMin, #chain do
    local j = chain[k]
    local d = abs((pos[j][2] - y0) / H - 0.45)
    if j ~= head and d < best then best = d; spine = j end
  end
  -- the neck: the chain joint just under the head that is above the spine
  local neck = head
  for k = #chain - 1, 1, -1 do if chain[k] ~= spine and (chainIx[chain[k]] or 0) > (chainIx[spine] or 0) then neck = chain[k]; break end end
  rig.spine, rig.neck = spine, neck
  -- named parts: the longest limb of each kind / side
  local function pick(name, ok)
    local bestL, bl = nil, 0
    for _, l in ipairs(rig.limbs) do if ok(l) and l.len > bl then bl = l.len; bestL = l end end
    rig[name] = bestL
  end
  pick("tailL", function(l) return l.kind == "tail" end)
  pick("armL", function(l) return l.kind == "arm" and l.side == "L" end)
  pick("armR", function(l) return l.kind == "arm" and l.side == "R" end)
  pick("legL", function(l) return l.kind == "leg" and l.side == "L" end)
  pick("legR", function(l) return l.kind == "leg" and l.side == "R" end)
  pick("legFL", function(l) return l.kind == "leg" and l.side == "L" and l.front == "F" end)
  pick("legFR", function(l) return l.kind == "leg" and l.side == "R" and l.front == "F" end)
  rig.tail = rig.tailL
  -- cpintro10: quadrupeds - the leg-based front body / hips / head / tail (M.quad) replace the head-chain guesses
  local q = M.quad(pos, parent, last)
  if q then rig.quad = q; rig.tailL, rig.tail = q.tail, q.tail end
  local nLeg = 0
  for _, l in ipairs(rig.limbs) do if l.kind == "leg" then nLeg = nLeg + 1 end end
  if not q and nLeg == 0 and n > 40 then rig.repose = true end -- (a broken rest skeleton - Raikou's: classify the posed frame)
  return rig
end

function M.rigOf(a, posed) -- cpintro10: posed = classify from the skeleton's current (clip-posed) world instead of its rest
  if a.rig ~= nil and not posed then return a.rig or nil end
  local sk = a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  if not sk or not sk.restWorld then a.rig = false; return nil end
  local src = (posed and sk.world) or sk.restWorld
  local pos, parent = {}, {}
  for i = 1, sk.n do pos[i] = v3(src[i]); parent[i] = sk.joints[i].parent or 0 end
  local ok, rig = pcall(M.classify, pos, parent)
  a.rig = ok and rig or false
  if ok and rig then
    M.stats.rigs = M.stats.rigs + 1
    if os.getenv("CPI_RIGLOG") == "1" then -- (harness check of the classification)
      local t = {}
      for _, l in ipairs(rig.limbs) do t[#t + 1] = l.kind .. l.side .. l.front .. ":" .. l.root .. "-" .. l.tip .. string.format("(%.1f)", l.len) end
      print(string.format("cpintro9 rig %s n%d H%.1f head %d spine %d neck %d | %s", tostring(a.archive or a.name), rig.n, rig.H, rig.head, rig.spine, rig.neck, table.concat(t, " ")))
      local ch = {} -- cpintro10: the chain (joint y z, subtree end) and each limb's parent
      for _, j in ipairs(rig.chain) do ch[#ch + 1] = string.format("%d(%.1f,%.1f;%d)", j, pos[j][2], pos[j][3], rig.last[j]) end
      local lp = {}
      for _, l in ipairs(rig.limbs) do lp[#lp + 1] = l.root .. "<" .. l.parent end
      print("cpintro10 chain " .. table.concat(ch, " ") .. " | parents " .. table.concat(lp, " "))
      local q = rig.quad
      print(string.format("cpintro10 quad %s posed %s repose %s", q and string.format("chest %d hip %d,%d snout %s neck %s tail %s fore %d front %d,%d",
        q.chest, q.hipJ[1], q.hipJ[2], tostring(q.snout), tostring(q.neck), q.tail and (q.tail.root .. "-" .. q.tail.tip) or "-", #q.fore, q.front[1], q.front[2]) or "none",
        tostring(posed and true or false), tostring(rig.repose)))
      for _, l in ipairs(rig.limbs) do
        local pp = {}
        for _, j in ipairs(l.path) do pp[#pp + 1] = string.format("%d(%.1f,%.1f,%.1f)", j, pos[j][1], pos[j][2], pos[j][3]) end
        print("cpintro10 limb " .. l.kind .. l.side .. " " .. table.concat(pp, " "))
      end
      if os.getenv("CPI_RIGDUMP") == "1" then
        for j = 1, #pos do print(string.format("cpintro10 joint %s %d %d %.2f %.2f %.2f", tostring(a.archive or a.name), j, parent[j], pos[j][1], pos[j][2], pos[j][3])) end
      end
    end
  elseif not ok then print("cpintro9 rig fail: " .. tostring(rig)) end
  return a.rig or nil
end

-- ---- world-space subtree turns -----------------------------------------------------------------------------------------
-- axis-angle -> 3x3 (row-major 9)
local function axisAngle(ax, ang)
  local l = sqrt(ax[1] * ax[1] + ax[2] * ax[2] + ax[3] * ax[3])
  if l < 1e-9 or abs(ang) < 1e-6 then return nil end
  local x, y, z = ax[1] / l, ax[2] / l, ax[3] / l
  local c, s = cos(ang), sin(ang)
  local t = 1 - c
  return { t * x * x + c, t * x * y - s * z, t * x * z + s * y,
           t * x * y + s * z, t * y * y + c, t * y * z - s * x,
           t * x * z - s * y, t * y * z + s * x, t * z * z + c }
end
M.axisAngle = axisAngle
-- turn joints i..last (a depth-first subtree) by Q about the point pv (all model space)
local function turn(world, i, last, Q, pv)
  for k = i, last do
    local w = world[k]
    if w then
      local r1, r2, r3, r5, r6, r7, r9, r10, r11 = w[1], w[2], w[3], w[5], w[6], w[7], w[9], w[10], w[11]
      w[1] = Q[1] * r1 + Q[2] * r5 + Q[3] * r9; w[2] = Q[1] * r2 + Q[2] * r6 + Q[3] * r10; w[3] = Q[1] * r3 + Q[2] * r7 + Q[3] * r11
      w[5] = Q[4] * r1 + Q[5] * r5 + Q[6] * r9; w[6] = Q[4] * r2 + Q[5] * r6 + Q[6] * r10; w[7] = Q[4] * r3 + Q[5] * r7 + Q[6] * r11
      w[9] = Q[7] * r1 + Q[8] * r5 + Q[9] * r9; w[10] = Q[7] * r2 + Q[8] * r6 + Q[9] * r10; w[11] = Q[7] * r3 + Q[8] * r7 + Q[9] * r11
      local dx, dy, dz = w[4] - pv[1], w[8] - pv[2], w[12] - pv[3]
      w[4] = pv[1] + Q[1] * dx + Q[2] * dy + Q[3] * dz
      w[8] = pv[2] + Q[4] * dx + Q[5] * dy + Q[6] * dz
      w[12] = pv[3] + Q[7] * dx + Q[8] * dy + Q[9] * dz
    end
  end
end
M.turn = turn

local function partOf(rig, part)
  if type(part) == "number" then return { root = part, tip = part, path = { part } } end
  local q = rig.quad -- cpintro10: quadrupeds - the front body about the hips, the head about the neck
  if q and part == "spine" then return { root = q.chest, tip = q.snout or q.chest, path = { q.chest }, fore = q.fore, hipJ = q.hipJ } end
  if q and (part == "head" or part == "neck") and q.neck then return { root = q.neck, tip = q.snout, path = { q.neck, q.snout } } end
  if q and (part == "ribbonL" or part == "ribbonR" or part == "cape") then return q[part] end -- cpintro11
  if q and q.gait and q.gait[part] then return q.gait[part] end -- cpchase1a: foreA / foreAlow / hindB ... (the gallop)
  if q and part == "capeTip" and q.cape then -- cpintro11: the cape's back half (a lift that curls, not a rigid fin)
    local p = q.cape.path
    local h = math.ceil(#p / 2)
    local sub = {}
    for k = h, #p do sub[#sub + 1] = p[k] end
    return { root = p[h], tip = p[#p], path = sub }
  end
  if (part == "legLlow" or part == "legRlow") and rig[part:sub(1, 4)] then -- cpgait1: a biped's shin (the leg's path from its middle joint: the knee)
    local p = rig[part:sub(1, 4)].path
    if not p or #p < 3 then return nil end
    local h = math.ceil(#p / 2)
    local sub = {}
    for k = h, #p do sub[#sub + 1] = p[k] end
    return { root = p[h], tip = p[#p], path = sub }
  end
  if part == "spine" then return { root = rig.spine, tip = rig.head, path = { rig.spine, rig.head } } end
  if part == "head" or part == "neck" then return { root = rig.neck, tip = rig.head, path = { rig.neck, rig.head } } end
  return rig[part]
end

-- apply an op list to a posed skeleton (after the clip). Returns how many ops ran.
function M.applyOps(sk, rig, ops)
  local world, last, nOps = sk.world, rig.last, 0
  for _, op in ipairs(ops) do
    local kind, P = op[1], partOf(rig, op[2])
    if P and P.root and world[P.root] then
      local pv = v3(world[P.root])
      if kind == "bend" and P.fore then -- cpintro10: a quadruped's rear / lunge: the front body turns about the hind hips
        local Q = axisAngle(op[4] or { 1, 0, 0 }, op[3] or 0)
        local h1, h2 = world[P.hipJ[1]], world[P.hipJ[2]]
        if Q and h1 and h2 then
          local hp = { (h1[4] + h2[4]) / 2, (h1[8] + h2[8]) / 2, (h1[12] + h2[12]) / 2 }
          for _, r in ipairs(P.fore) do turn(world, r[1], r[2], Q, hp) end
          nOps = nOps + 1
        end
      elseif kind == "bend" then
        local Q = axisAngle(op[4] or { 1, 0, 0 }, op[3] or 0)
        if Q then turn(world, P.root, last[P.root], Q, pv); nOps = nOps + 1 end
      elseif kind == "aim" then
        local tp = world[P.tip] and v3(world[P.tip])
        if tp then
          local v = { tp[1] - pv[1], tp[2] - pv[2], tp[3] - pv[3] }
          local lv = sqrt(v[1] ^ 2 + v[2] ^ 2 + v[3] ^ 2)
          local d = op[3]
          local ld = sqrt(d[1] ^ 2 + d[2] ^ 2 + d[3] ^ 2)
          if lv > 1e-6 and ld > 1e-6 then
            local cs = max(-1, min(1, (v[1] * d[1] + v[2] * d[2] + v[3] * d[3]) / (lv * ld)))
            local ax = { v[2] * d[3] - v[3] * d[2], v[3] * d[1] - v[1] * d[3], v[1] * d[2] - v[2] * d[1] }
            local Q = axisAngle(ax, acos(cs) * (op[4] or 1))
            if Q then turn(world, P.root, last[P.root], Q, pv); nOps = nOps + 1 end
            if Q and P.roots then for _, r in ipairs(P.roots) do if world[r] and last[r] then turn(world, r, last[r], Q, pv) end end end -- cptrail6: a wing of separate blade chains turns as one (CpcGait.WING_FAN)
          end
        end
      elseif kind == "whip" then -- a travelling wave down the chain: ang at the root, phase (radians) advancing with time
        local path = P.path or { P.root }
        local ax = op[5] or { 0, 1, 0 }
        for k, j in ipairs(path) do
          if world[j] then
            local fall = 1 / (1 + (k - 1) * 0.35)
            local Q = axisAngle(ax, (op[3] or 0) * fall * sin((op[4] or 0) - (k - 1) * 0.7))
            if Q then turn(world, j, last[j], Q, v3(world[j])) end
          end
        end
        nOps = nOps + 1
      end
    end
  end
  M.stats.ops = M.stats.ops + nOps
  return nOps
end

-- ---- the per-skeleton hooks -----------------------------------------------------------------------------------------------
local HsdAnim
local TAU = 2 * math.pi
local function wrapD(d) d = d % TAU; if d > math.pi then d = d - TAU end; return d end
-- crossfade: the previous clip's channels at its last frame, weight w (1 = all old)
local function blendHook(self, chan, clip, frame)
  local b = self.cpBlend
  if not (b and b.clip and b.w > 0.001) then return end
  HsdAnim = HsdAnim or require("src.colosseum.HsdAnim")
  local w = b.w
  for ji, tracks in pairs(b.clip.tracks) do
    local c = chan[ji]
    if c then
      for ch, tr in pairs(tracks) do
        local v = HsdAnim.evaluate(tr.keys, b.frame + tr.start)
        if v and v == v then
          if ch <= 3 then c[ch] = c[ch] + wrapD(v - c[ch]) * w else c[ch] = c[ch] + (v - c[ch]) * w end
        end
      end
    end
  end
  M.stats.blends = M.stats.blends + 1
end

-- install once per skeleton: a pose override (clip -> ops -> palette) and the blend chanHook
function M.hook(a)
  local sk = a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  if not sk or sk.cpHooked then return sk end
  sk.cpHooked = true
  local base = getmetatable(sk).pose
  sk.pose = function(self, clip, frame)
    local pal = base(self, clip, frame)
    if self.cpRepose and self.cpOps then -- cpintro10: a broken rest skeleton: the rig from this clip-posed frame (once)
      local a = self.cpRepose
      self.cpRepose = nil
      local r = M.rigOf(a, true)
      if r then r.repose = nil end
      self.cpRig = r
    end
    local dirty = false -- cpcanim2
    if self.cpOps and self.cpRig and #self.cpOps > 0 then
      dirty = M.applyOps(self, self.cpRig, self.cpOps) > 0
    end
    if self.cpAct then -- cpcanim2: the acting layer (CpcAct), over the ops
      local ok, r = pcall(require("src.colosseum.plus.intro.CpcAct").apply, self, self.cpAct)
      if ok then dirty = dirty or r else require("src.colosseum.plus.intro.CpcAct").stats.err = tostring(r) end
    end
    if dirty then self:_palette() end
    return pal
  end
  if not sk.chanHook then sk.chanHook = blendHook end
  return sk
end

-- before mesh:setPose in the player's drawActor: the spec's ops + the crossfade state. now = the player's clock (s)
function M.before(a, spec, now, newClip, oldClip, oldFrame)
  local sk = M.hook(a)
  if not sk then return end
  if newClip and oldClip and newClip ~= oldClip and (spec.blend or 0.22) > 0 then
    a.cpBlend = { clip = oldClip, frame = oldFrame or 0, t0 = now, dur = spec.blend or 0.22 }
  end
  local b = a.cpBlend
  if b then
    local k = (now - b.t0) / b.dur
    if k >= 1 or k < 0 then a.cpBlend = nil; sk.cpBlend = nil
    else b.w = 1 - k * k * (3 - 2 * k); sk.cpBlend = b end
  else sk.cpBlend = nil end
  local ops = spec.fx
  sk.cpOps = (ops and #ops > 0) and ops or nil
  sk.cpRig = sk.cpOps and M.rigOf(a) or nil
  if sk.cpRig and spec.rigFix then pcall(require("src.colosseum.plus.intro.CpcGait").fixRig, sk.cpRig, spec.rigFix) end -- cpgait1: the runners' measured legs
  if sk.cpRig and sk.cpRig.repose then sk.cpRepose = a end -- cpintro10 (classified again after this frame's clip pose)
end
function M.after(a)
  local sk = a.m and a.m.mesh and a.m.mesh.skin and a.m.mesh.skin.skeleton
  if sk then sk.cpOps, sk.cpRig, sk.cpBlend, sk.cpRepose = nil, nil, nil, nil end -- cpintro10: + cpRepose
  if sk then sk.cpAct = nil end -- cpcanim2
end

return M
