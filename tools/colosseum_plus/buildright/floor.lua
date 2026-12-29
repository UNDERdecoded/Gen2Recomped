-- cpfloor1 (CPLUS-FLOORTEX-1): BUILD-RIGHT audit "floor" - does an assembled + room's ground read as repeating squares?
-- Builds each room's dressed mesh as hm/HmGround does (no warp: ~0.1 s a room), draws its FLOOR layer from straight above
-- and measures the picture:
--   repeat  how strongly it matches itself one (or two) tiles over, less how it matches elsewhere (0 .. 1)
--   seam    the brightness step across the tile lines over the step everywhere (1 = no line)
--   stain   the same repeat asked of 5 u blocks (joints and grain averaged out) x their contrast: identical stains
--   score   5 good .. 1 bad; a tiled floor ("keep": plates, paving, parquet) is judged on its stains only
-- -> floor.tsv. Env: BR_ROOMS ("plus:a plus:b"; empty or "all" = every assembled room), FL_OFF=1 (FloorTex1 off: a
-- "before" table), FL_SHEETS=1 (sheets of thumbs, floor_NN.png - private: they show the player's own disc pictures).
local H = ...
local L, wait, f, OUT = H.L, H.wait, H.f, H.OUT
local G = require("src.colosseum.plus.hm.HmGround")
local D = require("src.colosseum.plus.hm.HmDress")
local FT = require("src.colosseum.plus.polish.FloorTex1")
if os.getenv("FL_OFF") == "1" then FT.ON = false end
local rooms = H.pf:content().rooms
local ids, ask = {}, os.getenv("BR_ROOMS") or ""
if ask == "" or ask == "all" then for id, r in pairs(rooms) do if type(r.ground) == "table" then ids[#ids + 1] = id end end
else for id in ask:gmatch("%S+") do if rooms[id] and type(rooms[id].ground) == "table" then ids[#ids + 1] = id end end end
table.sort(ids)
local N, WIN, B, Q = 512, 320, 64, 8
local g, floor, abs, sqrt = love.graphics, math.floor, math.abs, math.sqrt
local cv = g.newCanvas(N, N, { dpiscale = 1, format = "rgba8" })

local function measure(id, x0w, z0w, tu, tv, ox, oz)
  local u = WIN / N
  local lum, msk, s, n = {}, {}, 0, 0
  for j = 0, N - 1 do for i = 0, N - 1 do
    local r, gg, b, a = id:getPixel(i, j)
    local k, v = j * N + i, 0.299 * r + 0.587 * gg + 0.114 * b
    lum[k] = v; msk[k] = a > 0.5
    if a > 0.5 then s = s + v; n = n + 1 end
  end end
  if n < N * N * 0.05 then return nil end
  local mean, C = s / n, N / B
  local bm, hp, s2 = {}, {}, 0 -- high pass: less the mean of each 40 u block (light and tint are not a repeat)
  for bj = 0, C - 1 do for bi = 0, C - 1 do
    local q, c = 0, 0
    for j = bj * B, bj * B + B - 1, 2 do for i = bi * B, bi * B + B - 1, 2 do local k = j * N + i; if msk[k] then q = q + lum[k]; c = c + 1 end end end
    bm[bj * C + bi] = c > 0 and q / c or mean
  end end
  for j = 0, N - 1 do for i = 0, N - 1 do local k = j * N + i; hp[k] = lum[k] - bm[floor(j / B) * C + floor(i / B)]; if msk[k] then s2 = s2 + hp[k] ^ 2 end end end
  local function corr(t, m, W, dx, dz, st)
    dx, dz = floor(dx + 0.5), floor(dz + 0.5)
    local a, b, c, w = 0, 0, 0, 0
    for j = 0, W - 1 - dz, st do for i = 0, W - 1 - dx, st do
      local k, q = j * W + i, (j + dz) * W + i + dx
      if m[k] and m[q] then a = a + t[k] * t[q]; b = b + t[k] ^ 2; c = c + t[q] ^ 2; w = w + 1 end
    end end
    return w > 100 and a / sqrt(b * c + 1e-12) or 0
  end
  local pu, pv = tu / u, tv / u
  local function lat(t, m, W, k, st)
    local best = 0
    for e = 1, 2 do
      if pu * e < N * 0.7 then best = math.max(best, corr(t, m, W, pu * e / k, 0, st)) end
      if pv * e < N * 0.7 then best = math.max(best, corr(t, m, W, 0, pv * e / k, st)) end
    end
    return best
  end
  local off = 0
  for _, o in ipairs({ { 0.37, 0.21 }, { 0.61, 0.43 }, { 1.33, 0.29 }, { 0.29, 1.41 } }) do off = off + corr(hp, msk, N, pu * o[1], pv * o[2], 2) / 4 end
  local rep = math.max(0, lat(hp, msk, N, 1, 2) - math.max(0, off))
  local sg, sc, ag, ac = 0, 0, 0, 0
  local function edge(w0, t, st, idx)
    for a = 1, N - 2 do
      local w = (w0 + (a + 0.5) * u) / t
      local on = abs(w - floor(w + 0.5)) * t / u < 0.75
      for b = 0, N - 1, 4 do
        local k = idx(a, b)
        if msk[k - st] and msk[k + st] then local q = abs(lum[k + st] - lum[k - st]); if on then sg = sg + q; sc = sc + 1 else ag = ag + q; ac = ac + 1 end end
      end
    end
  end
  edge(x0w - ox, tu, 1, function(a, b) return b * N + a end)
  edge(z0w - oz, tv, N, function(a, b) return a * N + b end)
  local M8, bl, bk, v2, vc = N / Q, {}, {}, 0, 0
  for bj = 0, M8 - 1 do for bi = 0, M8 - 1 do
    local q, c, k = 0, 0, bj * M8 + bi
    for j = bj * Q, bj * Q + Q - 1, 2 do for i = bi * Q, bi * Q + Q - 1, 2 do local e = j * N + i; if msk[e] then q = q + hp[e]; c = c + 1 end end end
    bk[k] = c >= 12; bl[k] = c > 0 and q / c or 0
    if bk[k] then v2 = v2 + bl[k] ^ 2; vc = vc + 1 end
  end end
  local md = math.max(0.05, mean)
  return { con = sqrt(s2 / n) / md, rep = rep, seam = (sc > 0 and ac > 0) and (sg / sc) / math.max(1e-4, ag / ac) or 1,
    stain = sqrt(v2 / math.max(1, vc)) / md * math.max(0, lat(bl, bk, M8, Q, 1)), cover = n / (N * N) }
end

local function score(m, mode)
  if mode == "keep" then return m.stain > 0.10 and 2 or m.stain > 0.06 and 3 or m.stain > 0.03 and 4 or 5 end
  local grid = m.con * m.rep
  if m.stain > 0.09 or grid > 0.15 or (m.seam > 2.2 and m.rep > 0.3) then return 1 end
  if grid > 0.10 or (m.seam > 1.7 and m.rep > 0.3) then return 2 end
  if grid > 0.06 or (m.seam > 1.6 and m.rep > 0.15) then return 3 end
  return grid > 0.03 and 4 or 5
end

local TH, COLS, ROWS = 200, 8, 5
local sheets = os.getenv("FL_SHEETS") == "1"
local sheet, sn, si = sheets and g.newCanvas(TH * COLS, (TH + 14) * ROWS, { dpiscale = 1 }) or nil, 0, 0
local function flush()
  if not sheet or sn == 0 then return end
  si = si + 1
  local id = sheet:newImageData()
  local h = io.open(OUT .. ("floor_%02d.png"):format(si), "wb"); if h then h:write(id:encode("png"):getString()); h:close() end
  id:release(); sn = 0
  g.push("all"); g.setCanvas(sheet); g.clear(0, 0, 0, 1); g.pop()
end

local fh = io.open(OUT .. "floor.tsv", "w")
fh:write("room\tscore\tmode\tpicture\ttile\ttilev\trepeat\tseam\tstain\tcontrast\tacross\tcover\tms\ttris\tparts\n")
local count = {}
for ix, rid in ipairs(ids) do
  local ok, err = pcall(function()
    H.pf:roomIndex(f, rid)
    local rec = rooms[rid]
    local def = rec.ground
    pcall(function() require("src.colosseum.plus.polish.PolishRelief").enter(rec) end)
    if not (def.dress and def.dress.floor) then fh:write(rid .. "\t0\tno dressed floor\t-\t0\t0\t0\t0\t0\t0\t0\t0\t0\t0\t0\n"); return end
    local t0 = love.timer.getTime()
    local parts, tris, why = G.dressParts(f, def)
    if not parts then error("no parts: " .. tostring(why)) end
    local ms = (love.timer.getTime() - t0) * 1000
    local S = D.resolve(f, def.dress.floor)
    if not S then error("floor picture not in the cache") end
    local key = FT.key(def.dress.floor)
    local sh = FT.sheet(f, S, key)
    local mode = sh and sh.mode or "plain"
    local tu, tv = S.tile, S.tile / math.max(0.05, S.aspect)
    local cx, cz = (def.x0 + def.x1) / 2, (def.z0 + def.z1) / 2
    local e = rec.entries and rec.entries[1]
    if e and e[1] and e[3] and (def.x1 - def.x0 > WIN * 1.6 or def.z1 - def.z0 > WIN * 1.6) then cx, cz = e[1], e[3] - WIN * 0.2 end
    local yf = 0
    pcall(function() yf = tonumber(require("src.colosseum.plus.polish.PolishRelief").floorH(def._relief, cx, cz)) or 0 end)
    local w2, n0, f0 = WIN / 2, -(yf + 16), -(yf - 200)
    local vp = { 1 / w2, 0, 0, -cx / w2, 0, 0, -1 / w2, cz / w2, 0, -2 / (f0 - n0), 0, -(f0 + n0) / (f0 - n0), 0, 0, 0, 1 }
    local function draw(list)
      local mesh = D.mesh(f, list)
      if not mesh then return false end
      g.push("all"); g.reset(); g.setCanvas({ cv, depth = true }); g.clear(0, 0, 0, 0, true, 1)
      mesh:draw(vp, { flipY = 1, texMatrix = true })
      g.pop(); pcall(mesh.release, mesh)
      return true
    end
    local only, m = {}, nil
    for _, p in ipairs(parts) do if p.surface == "floor" then only[#only + 1] = p end end
    if #only > 0 and draw(only) then
      local id = cv:newImageData()
      m = measure(id, cx - w2, cz - w2, tu, tv, def.x0, def.z0)
      id:release()
    end
    local sc = m and score(m, mode) or 0
    count[sc] = (count[sc] or 0) + 1
    m = m or { rep = 0, seam = 1, stain = 0, con = 0, cover = 0 }
    fh:write(("%s\t%d\t%s\t%s\t%.0f\t%.0f\t%.3f\t%.2f\t%.4f\t%.3f\t%.1f\t%.2f\t%.0f\t%d\t%d\n"):format(rid, sc, mode, key, tu, tv, m.rep, m.seam, m.stain, m.con, 300 / tu, m.cover, ms, tris or 0, #parts))
    fh:flush()
    if sheet and draw(parts) then
      g.push("all"); g.reset(); g.setCanvas(sheet)
      local px, py = (sn % COLS) * TH, floor(sn / COLS) * (TH + 14)
      g.setBlendMode("alpha", "premultiplied"); g.draw(cv, px, py, 0, (TH - 2) / N); g.setBlendMode("alpha")
      g.setColor(1, 1, 0); g.print(("%s %d %s"):format(rid:sub(6), sc, mode), px + 1, py + TH - 2)
      g.pop()
      sn = sn + 1; if sn >= COLS * ROWS then flush() end
    end
  end)
  if not ok then L("floor: " .. rid .. " " .. tostring(err)) end
  if ix % 2 == 0 then wait(1) end
end
flush(); fh:close()
local t = {}
for k = 0, 5 do t[#t + 1] = k .. "=" .. (count[k] or 0) end
L("floor: rooms " .. #ids .. ", fix " .. tostring(FT.ON) .. ", scores " .. table.concat(t, " "))
