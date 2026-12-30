-- cpfloor2: the ROAD GROUND audit (build-right "roads"): every map drawn as a road segment - roads, the sea, the sea floor, the snow road.
-- At RD_FRACS ("0.2 0.5 0.8") of its length the ground alone is drawn from straight above, in road axes: the road (220 u) and the land
-- beside it (640 u). The picture minus its broad shade is compared with itself moved along / across / on the slant; `repeat` = the
-- strongest return (0 .. 1), `at` = how far away (u). Score: 5 under 0.2, 4 under 0.3, 3 under 0.45, 2 under 0.7, else 1. -> roads.tsv
-- Env: BR_ROOMS (default: every road), FL_OFF=1 (polish/FloorTex2 off; the terrain worker is another Lua state: keep it dead then).
local H = ...
local L, wait, f, OUT = H.L, H.wait, H.f, H.OUT
local RP = require("src.colosseum.plus.road.RoadPatch")
if os.getenv("FL_OFF") == "1" then require("src.colosseum.plus.polish.FloorTex2").ON = false end
pcall(function() require("src.colosseum.plus.scene.SceneTour").OFF = true end)
local g = love.graphics
local N = 512
local cv = g.newCanvas(N, N, { dpiscale = 1, format = "rgba8" })
local ids, ask = {}, os.getenv("BR_ROOMS") or ""
for id, r in pairs(H.pf:content().rooms) do
  if r.segment and (ask == "" or (" " .. ask .. " "):find(" " .. id .. " ", 1, true)) then ids[#ids + 1] = id end
end
table.sort(ids)

local function above(st, lx, lz, WIN)
  local fr = st.frame
  local cx, cz = fr:toWorld(lx, lz)
  local x1, z1 = fr:toWorld(lx + 1, lz)
  local x2, z2 = fr:toWorld(lx, lz + 1)
  local ax, az, bx, bz, w = x1 - cx, z1 - cz, x2 - cx, z2 - cz, WIN / 2
  local y = st.seg.height(cx, cz)
  local n0, f0 = -(y + 60), -(y - 400)
  local vp = { ax / w, 0, az / w, -(ax * cx + az * cz) / w, bx / w, 0, bz / w, -(bx * cx + bz * cz) / w, 0, -2 / (f0 - n0), 0, -(f0 + n0) / (f0 - n0), 0, 0, 0, 1 }
  g.push("all"); g.reset(); g.setCanvas({ cv, depth = true }); g.clear(0, 0, 0, 0, true, 1)
  local o = { flipY = 1, texMatrix = true }
  pcall(function() st.stream:draw(vp, o); local m = st.waterMeshes; if m and m.ribbon then m.ribbon:draw(vp, o) end end)
  g.pop()
  return cv:newImageData()
end
local function measure(id, WIN, W)
  local ox, B, D = math.floor((N - W) / 2), 32, N
  local lum, bm, bw, bh = {}, {}, math.ceil(W / 32), N / 32
  for j = 0, D - 1 do for i = 0, W - 1 do local r, gg, b = id:getPixel(ox + i, j); lum[j * W + i] = 0.299 * r + 0.587 * gg + 0.114 * b end end
  for bj = 0, bh - 1 do for bi = 0, bw - 1 do
    local q, c = 0, 0
    for j = bj * B, bj * B + B - 1, 2 do for i = bi * B, math.min(W, bi * B + B) - 1, 2 do q = q + lum[j * W + i]; c = c + 1 end end
    bm[bj * bw + bi] = q / math.max(1, c)
  end end
  local hp = {}
  for j = 0, D - 1 do for i = 0, W - 1 do
    local x, y = i / B - 0.5, j / B - 0.5
    local x0, y0 = math.floor(x), math.floor(y)
    local a, b = x - x0, y - y0
    local function q(u, v) return bm[math.max(0, math.min(bh - 1, v)) * bw + math.max(0, math.min(bw - 1, u))] end
    hp[j * W + i] = lum[j * W + i] - ((q(x0, y0) * (1 - a) + q(x0 + 1, y0) * a) * (1 - b) + (q(x0, y0 + 1) * (1 - a) + q(x0 + 1, y0 + 1) * a) * b)
  end end
  local best, at, way = 0, 0, "-"
  for _, dir in ipairs({ { 1, 0, "across" }, { 0, 1, "along" }, { 1, 1, "slant" } }) do
    local low = 1
    for d = 1, math.floor(math.min(W, D) * 0.62) do
      local dx, dy, a, b, c = dir[1] * d, dir[2] * d, 0, 0, 0
      for j = 0, D - 1 - dy, 2 do for i = 0, W - 1 - dx, 2 do local p, r = hp[j * W + i], hp[(j + dy) * W + i + dx]; a = a + p * r; b = b + p * p; c = c + r * r end end
      local k = a / math.sqrt(b * c + 1e-12)
      low = math.min(low, k)
      if low < 0.12 and k > best then best, at, way = k, d * WIN / N, dir[3] end
    end
  end
  return best, at, way
end

local fh = io.open(OUT .. "roads.tsv", "w")
fh:write("room\tfrac\tground\tscore\trepeat\tat_u\tway\n")
local count = { 0, 0, 0, 0, 0 }
for _, room in ipairs(ids) do
  pcall(H.warpTo, room, 1); H.unbox(); wait(60)
  local st = RP.state
  if not (st and st.seg and st.stream and f.rec and f.rec.name == room) then L("roads: " .. room .. " no road state")
  else
    for fr in (os.getenv("RD_FRACS") or "0.2 0.5 0.8"):gmatch("[%d%.]+") do
      local z = math.floor(st.seg.length * tonumber(fr))
      local x = st.seg.roadX(z)
      local wx, wz = st.frame:toWorld(x, z)
      st.x, st.z, st.y = wx, wz, st.coll:sample(wx, wz)
      f.player.x, f.player.z, f.player.y = wx, wz, st.y
      for _ = 1, 40 do wait(15); if st.stream:nearReady(wx, wz) then break end end
      wait(30)
      local half = st.seg.roadHalf or 56
      for _, w in ipairs({ { "road", x, 220, math.min(N, math.floor(half * 1.7 / 220 * N)) }, { "land", x + half + 420, 640, N } }) do
        local id = above(st, w[2], z, w[3])
        local r, at, way = measure(id, w[3], w[4])
        id:release()
        local s = r < 0.2 and 5 or r < 0.3 and 4 or r < 0.45 and 3 or r < 0.7 and 2 or 1
        count[s] = count[s] + 1
        fh:write(("%s\t%s\t%s\t%d\t%.3f\t%.1f\t%s\n"):format(room, fr, w[1], s, r, at, way)); fh:flush()
      end
    end
  end
end
fh:close()
L(("roads: %d maps, scores 1=%d 2=%d 3=%d 4=%d 5=%d"):format(#ids, count[1], count[2], count[3], count[4], count[5]))
