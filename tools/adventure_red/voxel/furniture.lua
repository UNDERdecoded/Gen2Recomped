-- LAPTOPS AND THE TABLES THEY STAND ON, SERVER TOWERS, FILING CABINETS, CRATES (interiors, primary 02D4BB4).
-- models(newModel) -> { name = builder } for gen_setpieces.lua; patterns() -> list for setpiece_patterns.lua.  Ids only, no pixels.
-- Every builder lists in its window the tiles whose art it wears; `v` below counts down that window.
local F = {}
local function V(x, y, z, u, v) return { x, y, z, u, v } end
local function quad(m, a, b, c, d) m.add(a, b, c); m.add(a, c, d) end
local function both(m, a, b, c, d) quad(m, a, b, c, d); quad(m, d, c, b, a) end
-- a block with its own art on top, front and the other three sides ({ u0, u1, v0, v1 } each)
local function block(m, x0, x1, y0, y1, z0, z1, top, front, side)
  quad(m, V(x0, y1, z0, top[1], top[3]), V(x0, y1, z1, top[1], top[4]), V(x1, y1, z1, top[2], top[4]), V(x1, y1, z0, top[2], top[3]))
  both(m, V(x0, y0, z1, front[1], front[4]), V(x1, y0, z1, front[2], front[4]), V(x1, y1, z1, front[2], front[3]), V(x0, y1, z1, front[1], front[3]))
  local s = side or front
  for _, e in ipairs({ { x1, z1, x1, z0 }, { x1, z0, x0, z0 }, { x0, z0, x0, z1 } }) do
    both(m, V(e[1], y0, e[2], s[1], s[4]), V(e[3], y0, e[4], s[2], s[4]), V(e[3], y1, e[4], s[2], s[3]), V(e[1], y1, e[2], s[1], s[3]))
  end
end
-- An open laptop on a surface at height H: the keyboard lies, the screen stands up behind it and leans back.  Its drawing is 14 wide and
-- begins at row v0 (screen 9 rows, keyboard 8.5).  at(a, b): the ground plan, a = across (-7..7), b = from the hinge towards whoever sits there.
local function laptop(m, H, v0, at)
  local K, T = 8.2, 1.3
  local function P(a, b, y, u, v) local x, z = at(a, b); return V(x, y, z, u, v) end
  both(m, P(-7, 0, H + T, 1.1, v0 + 9.1), P(-7, K, H + T, 1.1, v0 + 17.4), P(7, K, H + T, 14.9, v0 + 17.4), P(7, 0, H + T, 14.9, v0 + 9.1))
  for _, e in ipairs({ { -7, K, 7, K }, { 7, K, 7, 0 }, { -7, 0, -7, K } }) do
    both(m, P(e[1], e[2], H, 2.1, v0 + 0.9), P(e[3], e[4], H, 13.9, v0 + 0.9), P(e[3], e[4], H + T, 13.9, v0 + 0.3), P(e[1], e[2], H + T, 2.1, v0 + 0.3))
  end
  local Y0, Y1, B0, B1, D = H + T, H + 10, 0.6, -2.2, 1      -- the screen's foot and top, how far each is set, its thickness
  both(m, P(-7, B0, Y0, 1.1, v0 + 8.9), P(7, B0, Y0, 14.9, v0 + 8.9), P(7, B1, Y1, 14.9, v0 + 0.2), P(-7, B1, Y1, 1.1, v0 + 0.2))
  local lid = { 2.1, 13.9, v0 + 1.1, v0 + 2.9 }
  both(m, P(7, B0 - D, H, lid[1], lid[4]), P(-7, B0 - D, H, lid[2], lid[4]), P(-7, B1 - D, Y1, lid[2], lid[3]), P(7, B1 - D, Y1, lid[1], lid[3]))
  both(m, P(-7, B1 - D, Y1, 2.1, v0 + 0.2), P(-7, B1, Y1, 2.1, v0 + 0.8), P(7, B1, Y1, 13.9, v0 + 0.8), P(7, B1 - D, Y1, 13.9, v0 + 0.2))
  for _, s in ipairs({ -7, 7 }) do
    both(m, P(s, B0 - D, Y0, 1.1, v0 + 8.5), P(s, B0, Y0, 1.9, v0 + 8.5), P(s, B1, Y1, 1.9, v0 + 1), P(s, B1 - D, Y1, 1.1, v0 + 1))
  end
end
local function south(cx, z) return function(a, b) return cx + a, z + b end end
local function east(x, cz) return function(a, b) return x + b, cz - a end end
local function west(x, cz) return function(a, b) return x - b, cz + a end end

-- STONES ON THE ISLAND OF THE ANCIENTS (08C7BF4_02D5064): a thick slab cut along its drawing's outline (48 px wide, foot at row 47)
local function slab(m, line, cu, cv, zf, depth, scale)
  local function P(q, z, k) local u, v = q[1] + (cu - q[1]) * (k or 0), q[2] + (cv - q[2]) * (k or 0); return V(q[1], (47 - q[2]) * scale, z, u, v) end
  local mid = { cu, cv }
  for i, a in ipairs(line) do
    local b = line[i % #line + 1]
    m.add(P(mid, zf), P(a, zf, 0.02), P(b, zf, 0.02)); m.add(P(mid, zf), P(b, zf, 0.02), P(a, zf, 0.02))
    m.add(P(mid, zf - depth, 0.02), P(b, zf - depth, 0.04), P(a, zf - depth, 0.04)); m.add(P(mid, zf - depth, 0.02), P(a, zf - depth, 0.04), P(b, zf - depth, 0.04))
    both(m, P(a, zf, 0.05), P(b, zf, 0.05), P(b, zf - depth, 0.17), P(a, zf - depth, 0.17))      -- (the rim wears the dark stone just inside the outline)
  end
end

function F.models(newModel, lathe)
  local M = {}
  M.monument = function()
    local m = newModel('adventure red stone tablet', 3, 1, { { 813, 814, 815 }, { 821, 822, 823 }, { 829, 830, 831 } })
    slab(m, { { 11, 43 }, { 12, 35 }, { 12, 23 }, { 15, 21 }, { 14, 16 }, { 14.5, 10.5 }, { 18.5, 9 }, { 19.5, 4.5 }, { 24, 3 }, { 32, 4 }, { 37, 5 }, { 41, 9 }, { 42, 14 }, { 42, 23 }, { 43.5, 25 }, { 43.5, 32 }, { 42.5, 35 }, { 45, 41 }, { 43, 45 }, { 36, 46.8 }, { 18, 46.8 } }, 28, 25, 14, 11, 0.95)
    return m
  end
  M.monument_beast = function()
    local m = newModel('adventure red stone beast', 3, 1, { { 824, 825, 826 }, { 832, 833, 834 }, { 840, 841, 842 } })
    slab(m, { { 3, 42 }, { 4.5, 36 }, { 6, 31 }, { 5.5, 24 }, { 6, 17 }, { 7, 11 }, { 10, 6.5 }, { 15, 3 }, { 22, 2.5 }, { 28, 4 }, { 33, 9 }, { 35, 15 }, { 35.5, 24 }, { 36, 31 }, { 38, 35 }, { 39.5, 41 }, { 37, 45 }, { 30, 46.8 }, { 13, 46.8 } }, 20, 25, 15, 14, 0.95)
    return m
  end
  -- THE CLONE TUBES of the laboratory (02D4C8C) with the piece of wall they stand against: foot, glass, a wide white head with a green cap
  M.clonetube = function()
    local m = newModel('adventure red clone tube', 3, 4, { { 104, 712, 713, 714 }, { 112, 720, 721, 722 }, { 753, 753, 729, 742 }, { 732, 732, 733, 735 } })
    for x = 0, 32, 16 do
      quad(m, V(x, 0, 32, 0.1, 31.9), V(x + 16, 0, 32, 15.9, 31.9), V(x + 16, 32, 32, 15.9, 0.1), V(x, 32, 32, 0.1, 0.1))
      quad(m, V(x, 32, 0, 0.1, 0.1), V(x, 32, 32, 0.1, 15.9), V(x + 16, 32, 32, 15.9, 15.9), V(x + 16, 32, 0, 15.9, 0.1))
    end
    local prof = { { 0, 12.4, 54 }, { 2.5, 13.4, 51.5 }, { 5, 14.4, 47.5 }, { 8, 14, 42 }, { 9, 10.6, 39.5 }, { 25, 10.6, 29 }, { 26, 13.4, 25.5 }, { 29, 14.4, 21 }, { 32, 12.6, 17.5 }, { 33, 7.2, 14.8 }, { 35.5, 6.4, 11.5 }, { 37, 0, 9 } }
    lathe(m, 24, 47.5, prof, 16, function(x) return 40 + (x - 24) * 0.97 end, function(y)
      for i = 1, #prof - 1 do local a, b = prof[i], prof[i + 1]; if y <= b[1] then return a[3] + (b[3] - a[3]) * (y - a[1]) / (b[1] - a[1]) end end
      return prof[#prof][3]
    end, 54)
    return m
  end
  -- THE BIG WHITE TABLE (02D4ECC) under a laptop: its plain top, with the open edges named as in tables.lua.  702 / 701 carry the laptop's drawing
  local function white(m, z0, z1, edges, v)      -- v: the first row of 701 in the window (its rows 7..15 are bare table)
    local H, A = 10, { 5.1, 13.9, v + 8.1, v + 14.9 }
    quad(m, V(0, H, z0, A[1], A[3]), V(0, H, z1, A[1], A[4]), V(16, H, z1, A[2], A[4]), V(16, H, z0, A[2], A[3]))
    local rim = { 1.1, 2.9, v + 8.1, v + 14.9 }
    for _, e in ipairs({ { 'L', 0, z0, 0, z1 }, { 'R', 16, z1, 16, z0 }, { 'T', 16, z0, 0, z0 } }) do if edges:find(e[1]) then
      both(m, V(e[2], H - 4, e[3], rim[1], rim[4]), V(e[4], H - 4, e[5], rim[2], rim[4]), V(e[4], H, e[5], rim[2], rim[3]), V(e[2], H, e[3], rim[1], rim[3])) end end
    if edges:find('T') then for _, x in ipairs({ edges:find('L') and 0.6, edges:find('R') and 12.4 }) do if x then block(m, x, x + 3, 0, H, z0 + 0.4, z0 + 3.4, rim, rim) end end end
  end
  M.laptop_white = function() local m = newModel('adventure red laptop on the white table', 1, 2, { { 702 }, { 701 } }); white(m, 0, 32, 'L', 16); laptop(m, 10, 4, south(8, 13)); return m end
  M.laptop_white_end = function() local m = newModel('adventure red laptop at the head of a table', 1, 1, { { 794 }, { 702 }, { 701 } }); white(m, 0, 16, 'LRT', 32); laptop(m, 10, 20, south(8, 4.5)); return m end
  for id, e in pairs({ [803] = 'R', [804] = 'RT', [805] = 'LT' }) do
    M['laptop_side_' .. id] = function()
      local m = newModel('adventure red laptop from the side', 1, 1, { { id }, { 702 }, { 701 } })
      white(m, 0, 16, e, 32); laptop(m, 10, 20, id == 805 and west(11, 8) or east(5, 8)); return m
    end
  end
  -- the laboratory's long desk, one cell with a laptop (desk_c8c_698 of tables.lua without the drawing on its top)
  M.laptop_desk = function()
    local m = newModel('adventure red laptop on the laboratory desk', 1, 1, { { 699 }, { 698 }, { 702 }, { 670 } })
    quad(m, V(0, 11, 0, 0.1, 48.1), V(0, 11, 17, 0.1, 63.9), V(16, 11, 17, 15.9, 63.9), V(16, 11, 0, 15.9, 48.1))
    both(m, V(0, 6, 17, 0.1, 35.4), V(16, 6, 17, 15.9, 35.4), V(16, 11, 17, 15.9, 32.6), V(0, 11, 17, 0.1, 32.6))
    laptop(m, 11, 13, south(8, 6)); return m
  end
  -- the laboratory's low table (645 646 647 over 653 654 655), one cell wide each
  for _, id in ipairs({ 645, 646, 647, 698 }) do
    M['labtable_' .. id] = function()
      local lap = id == 698
      local m = newModel('adventure red laboratory table', 1, 2, { { lap and 646 or id }, { id == 645 and 653 or id == 647 and 655 or 654 }, { 699 }, { 698 } })
      local x0, x1, H = id == 645 and 1 or 0, id == 647 and 15 or 16, 10
      block(m, x0, x1, H - 3, H, 4, 19, { x0 + .1, x1 - .1, 4.6, 15.9 }, { x0 + .1, x1 - .1, 16.1, 18.9 }, { 5.1, 10.9, 16.1, 18.9 })
      for _, l in ipairs({ id == 645 and { 2.5, 3.1, 7.4 } or false, id == 647 and { 9, 9.1, 13.4 } or false }) do if l then
        for _, z in ipairs({ 5, 14 }) do block(m, l[1], l[1] + 4.5, 0, H - 3, z, z + 4.5, { l[2], l[3], 19.1, 21.9 }, { l[2], l[3], 19.1, 21.9 }) end end end
      if lap then laptop(m, H, 45, south(8, 8.5)) end
      return m
    end
  end
  -- ... and the big ones of the same wood, several cells deep: far row, middle rows (710 670 711), near row
  for j, row in ipairs({ { 645, 646, 647 }, { 710, 670, 711 }, { 653, 654, 655 } }) do for i, id in ipairs(row) do
    M['bigtable_' .. id] = function()
      local m, H = newModel('adventure red big laboratory table', 1, 1, { { id }, { ({ 645, 646, 647 })[i] }, { ({ 653, 654, 655 })[i] }, { 654 }, { 653 }, { 655 } }), 10
      local x0, x1, z0, z1 = i == 1 and 1 or 0, i == 3 and 15 or 16, j == 1 and 4 or 0, j == 3 and 3 or 16
      local v0, v1 = j == 1 and 4.6 or j == 2 and 0.1 or 29, j == 3 and 31.9 or 15.9
      quad(m, V(x0, H, z0, x0 + .1, v0), V(x0, H, z1, x0 + .1, v1), V(x1, H, z1, x1 - .1, v1), V(x1, H, z0, x1 - .1, v0))
      local function rim(ax, az, bx, bz) both(m, V(ax, H - 3, az, 0.6, 50.9), V(bx, H - 3, bz, 15.4, 50.9), V(bx, H, bz, 15.4, 48.1), V(ax, H, az, 0.6, 48.1)) end
      if j == 1 then rim(x1, z0, x0, z0) elseif j == 3 then rim(x0, z1, x1, z1) end
      if i == 1 then rim(x0, z0, x0, z1) elseif i == 3 then rim(x1, z1, x1, z0) end
      if i ~= 2 and j ~= 2 then
        local x, z, u, v = i == 1 and 2.5 or 9, j == 1 and 5 or -2, i == 1 and 3.1 or 9.1, i == 1 and 64 or 80
        block(m, x, x + 4.5, 0, H - 3, math.max(0, z), z + 4.5, { u, u + 4.3, v + 3.1, v + 5.9 }, { u, u + 4.3, v + 3.1, v + 5.9 })
      end
      return m
    end
  end end
  -- the table under its blue cloth (02D4F8C), by columns
  for name, c in pairs({ l = { 72, 80, 'L' }, m = { 207, 684, '' }, r = { 73, 81, 'R' }, lap = { 688, 689, '' } }) do
    M['clothtable_' .. name] = function()
      local lap = name == 'lap'
      local w = lap and { { 207 }, { 684 }, { 688 }, { 689 } } or { { c[1] }, { c[2] } }
      local m, H = newModel('adventure red cloth table', 1, 2, w), 10
      local x0, x1 = c[3] == 'L' and 0.6 or 0, c[3] == 'R' and 15.4 or 16
      block(m, x0, x1, H - 4, H, 0, 25, { x0 + .1, x1 - .1, 0.6, 23.9 }, { x0 + .1, x1 - .1, 24.2, 27.8 }, { 5.1, 10.9, 24.2, 27.8 })
      for _, l in ipairs({ c[3] == 'L' and { 1.4, 1.6, 5.9 } or false, c[3] == 'R' and { 10.2, 10.1, 14.4 } or false }) do if l then
        for _, z in ipairs({ 1, 20 }) do block(m, l[1], l[1] + 4.4, 0, H - 4, z, z + 4.4, { l[2], l[3], 28.1, 31.4 }, { l[2], l[3], 28.1, 31.4 }) end end end
      if lap then laptop(m, H, 35, south(8, 11)) end
      return m
    end
  end
  -- the banquet table under the same cloth, as long and wide as a map draws it: one cell at a time (left, middle, right x far, middle, near)
  for j, row in ipairs({ { 72, 207, 73 }, { 197, 215, 199 }, { 190, 191, 183 } }) do for i, id in ipairs(row) do
    M['banquet_' .. id] = function()
      local m, H = newModel('adventure red banquet table', 1, 1, { { id }, { 190 }, { 183 } }), 10
      local x0, x1, z1 = i == 1 and 0.6 or 0, i == 3 and 15.4 or 16, j == 3 and 11 or 16
      quad(m, V(x0, H, 0, x0 + .1, 0.1), V(x0, H, z1, x0 + .1, j == 3 and 7.8 or 15.9), V(x1, H, z1, x1 - .1, j == 3 and 7.8 or 15.9), V(x1, H, 0, x1 - .1, 0.1))
      if j == 3 then both(m, V(x0, H - 4, z1, x0 + .1, 11.8), V(x1, H - 4, z1, x1 - .1, 11.8), V(x1, H, z1, x1 - .1, 8.2), V(x0, H, z1, x0 + .1, 8.2)) end
      if j == 1 then both(m, V(x1, H - 4, 0, 6.1, 27.8), V(x0, H - 4, 0, 14.9, 27.8), V(x0, H, 0, 14.9, 24.2), V(x1, H, 0, 6.1, 24.2)) end
      if i ~= 2 then
        local x = i == 1 and x0 or x1
        both(m, V(x, H - 4, 0, 6.1, 27.8), V(x, H - 4, z1, 14.9, 27.8), V(x, H, z1, 14.9, 24.2), V(x, H, 0, 6.1, 24.2))
        if j ~= 2 then local lx, z = i == 1 and 1.2 or 10.8, j == 1 and 0.8 or 6; block(m, lx, lx + 4, 0, H - 4, z, z + 4, { 1.6, 4.4, 28.1, 30.4 }, { 1.6, 4.4, 28.1, 30.4 }) end
      end
      return m
    end
  end end
  -- the wooden desk along a bedroom's wall (02D4C74): 664 its left end with the laptop, 25 the middle, 657 the end with the drawers
  for id, _ in pairs({ [664] = 1, [25] = 1, [657] = 1 }) do
    M['walldesk_' .. id] = function()
      local m, H = newModel('adventure red bedroom desk', 1, 1, { { 17 }, { 25 }, { 650 }, { 664 }, { id } }), 10
      local x0, x1 = id == 664 and 0.4 or 0, id == 657 and 15.6 or 16
      block(m, x0, x1, H - 1.8, H, 0, 13, { x0 + .1, x1 - .1, 16.1, 22.9 }, { x0 + .1, x1 - .1, 23.1, 24.9 }, { 5.1, 10.9, 23.1, 24.9 })
      if id == 664 then for _, z in ipairs({ 1, 9.6 }) do block(m, 1.2, 3.8, 0, H - 1.8, z, z + 2.6, { 2.1, 3.9, 74.1, 78 }, { 2.1, 3.9, 74.1, 78 }) end; laptop(m, H, 35, south(8, 3.8)) end
      if id == 657 then block(m, 1.2, 14.6, 0.6, H - 1.8, 1, 12, { 2.1, 13.9, 73.1, 74.9 }, { 1.2, 14.8, 72.6, 79.4 }, { 1.2, 2.8, 72.6, 79.4 }) end
      return m
    end
  end
  -- the little table on the red rug of the television room (02D4EB4)
  M.laptop_small = function()
    local m, H = newModel('adventure red laptop on a small table', 2, 2, { { 658, 689 }, { 657, 659 } }), 9
    block(m, 1, 31, H - 2, H, 12, 25, { 17.1, 29.9, 13.1, 21.9 }, { 17.1, 29.9, 22.6, 24.9 })
    for _, x in ipairs({ 1.6, 27.6 }) do for _, z in ipairs({ 13, 21.6 }) do block(m, x, x + 2.8, 0, H - 2, z, z + 2.8, { 28.1, 30.4, 26.1, 30.9 }, { 28.1, 30.4, 26.1, 30.9 }) end end
    laptop(m, H, 4, south(8, 15.4)); return m
  end
  -- a laptop left on the grass between two plants (02D4D4C)
  M.laptop_floor = function() local m = newModel('adventure red laptop on the ground', 1, 1, { { 713 }, { 712 } }); laptop(m, 0, 12, south(8, 4.5)); return m end
  -- SERVER TOWERS and FILING CABINETS: { upper tile, lower tile }.  `_w`: against a wall, which keeps the upper cell
  for name, w in pairs({ ecc = { 662, 661 }, teal = { 228, 797 }, c8c = { 693, 692 }, e9c = { 651, 659 }, d7c = { 670, 678 } }) do
    for tail, z in pairs({ [''] = 16, _w = 0 }) do
      M['server_' .. name .. tail] = function()
        local m = newModel('adventure red server tower', 1, z > 0 and 2 or 1, { { w[1] }, { w[2] } })
        block(m, 2, 14, 0, 23, z + 1.5, z + 13, { 3.1, 12.9, 5.1, 6.9 }, { 2.1, 14.9, 4.2, 29.8 }, { 12.1, 13.9, 10.1, 27.9 }); return m
      end
    end
  end
  for name, w in pairs({ ecc = { 695, 694 }, teal = { 223, 789 }, c8c = { 686, 687 }, e9c = { 662, 670 } }) do
    for tail, z in pairs({ [''] = 16, _w = 0 }) do
      M['cabinet_' .. name .. tail] = function()
        local m = newModel('adventure red filing cabinet', 1, z > 0 and 2 or 1, { { w[1] }, { w[2] } })
        block(m, 1.2, 14.8, 0, 13, z + 1, z + 13, { 1.2, 14.8, 3.3, 15.9 }, { 1.2, 14.8, 17.2, 30.8 }, { 2.1, 4.9, 20.1, 29.9 }); return m
      end
    end
  end
  -- CRATES with a strip of tape: a single one, or the rear part of a stack, which shows only its lids
  for name, c in pairs({ ecc = { 663, 714 }, any = { 78, 93 } }) do
    M['crate_' .. name] = function() local m = newModel('adventure red crate', 1, 1, { { c[1] } })
      block(m, 0.3, 15.7, 0, 12, 1.5, 16, { 0.1, 15.9, 0.1, 7.9 }, { 0.1, 15.9, 8.1, 15.9 }); return m end
    M['crates_' .. name] = function() local m = newModel('adventure red crates', 1, 1, { { c[2] }, { c[1] } })
      block(m, 0.3, 15.7, 0, 12, 0, 16, { 0.1, 15.9, 0.1, 15.9 }, { 0.1, 15.9, 24.1, 31.9 }); return m end
  end
  return M
end

function F.patterns()
  local L = {}
  local function add(sec, model, cells, o)
    local q = { name = o and o.name or 'furniture', model = model, anyFloor = true, secondary = sec and { sec } or nil, home = o and o.home or 'walk', match = {}, claim = {}, origin = o and o.origin or { 0, 0 } }
    for _, c in ipairs(cells) do
      q.match[#q.match + 1] = { c[1], c[2], c[3] }
      if not c.see then q.claim[#q.claim + 1] = { c[1], c[2], c[3] } end      -- (`see`: only looked at)
    end
    L[#L + 1] = q
  end
  local ECC, C8C, F8C, C74, E9C = '02D4ECC', '02D4C8C', '02D4F8C', '02D4C74', '02D4E9C'
  add(ECC, 'laptop_white', { { 0, 0, { 702 } }, { 0, 1, { 701 } } })
  add(ECC, 'laptop_white_end', { { 0, 0, { 794 } } })
  for _, id in ipairs({ 803, 804, 805 }) do add(ECC, 'laptop_side_' .. id, { { 0, 0, { id } } }) end
  for _, t in ipairs({ { 645, 653 }, { 646, 654 }, { 647, 655 }, { 698, 654 } }) do add(C8C, 'labtable_' .. t[1], { { 0, 0, { t[1] } }, { 0, 1, { t[2] } } }, { home = 649 }) end
  for i, mid in ipairs({ 710, 670, 711 }) do
    local far, near = ({ 645, 646, 647 })[i], ({ 653, 654, 655 })[i]
    add(C8C, 'bigtable_' .. mid, { { 0, 0, { mid } }, i == 2 and { 0, -1, { 646, 670 }, see = 1 } or nil }, { home = 649 })      -- (670 is also a stool on the bare floor)
    add(C8C, 'bigtable_' .. far, { { 0, 0, { far } }, { 0, 1, { mid }, see = 1 } }, { home = 649 })
    add(C8C, 'bigtable_' .. near, { { 0, 0, { near } }, { 0, -1, { mid }, see = 1 } }, { home = 649 })
  end
  add(C8C, 'laptop_desk', { { 0, 0, { 698 } }, { 0, 1, { 702, 676 }, see = 1 } }, { home = 122 })
  add(F8C, 'clothtable_lap', { { 0, 0, { 688 } }, { 0, 1, { 689 } } }, { home = 300 })
  add(F8C, 'clothtable_m', { { 0, 0, { 207 } }, { 0, 1, { 684 } } }, { home = 300 })
  add(F8C, 'clothtable_l', { { 0, 0, { 72 } }, { 0, 1, { 80 } }, { 1, 0, { 688 }, see = 1 } }, { home = 300 })
  add(F8C, 'clothtable_r', { { 0, 0, { 73 } }, { 0, 1, { 81 } }, { -1, 0, { 688 }, see = 1 } }, { home = 300 })
  add(C74, 'walldesk_664', { { 0, 0, { 664 } } }); add(C74, 'walldesk_25', { { 0, 0, { 25 } } }); add(C74, 'walldesk_657', { { 0, 0, { 657 } } })
  add('02D4EB4', 'laptop_small', { { 0, 0, { 658 } }, { 1, 0, { 689 } }, { 0, 1, { 657 } }, { 1, 1, { 659 } } }, { home = 196 })
  add('02D4D4C', 'laptop_floor', { { 0, 0, { 712 } } }, { home = 643 })
  local function tower(kind, sec, name, up, low, wall)
    add(sec, kind .. '_' .. name .. (wall and '_w' or ''), { { 0, 0, low }, { 0, -1, up, see = wall } }, { name = kind, origin = { 0, wall and 0 or -1 } })
  end
  tower('server', ECC, 'ecc', { 662, 689 }, { 661 }); tower('server', ECC, 'ecc', { 687, 688 }, { 661 }, 1); tower('server', ECC, 'teal', { 228, 231, 234 }, { 797 }, 1)
  tower('server', C8C, 'c8c', { 693, 709 }, { 692 }, 1)
  tower('server', E9C, 'e9c', { 651 }, { 659 }); tower('server', E9C, 'e9c', { 652 }, { 659 }, 1)
  tower('server', '02D4D7C', 'd7c', { 670 }, { 678 })
  tower('cabinet', ECC, 'ecc', { 695 }, { 694 }); tower('cabinet', ECC, 'ecc', { 690, 696 }, { 694 }, 1); tower('cabinet', ECC, 'teal', { 223 }, { 789 }, 1)
  tower('cabinet', C8C, 'c8c', { 685, 686 }, { 687 }, 1)
  tower('cabinet', E9C, 'e9c', { 662 }, { 670 }); tower('cabinet', E9C, 'e9c', { 663 }, { 670 }, 1)
  add(ECC, 'crate_ecc', { { 0, 0, { 663 } } }, { name = 'crate' }); add(ECC, 'crates_ecc', { { 0, 0, { 714, 798 } } }, { name = 'crate' })
  add(nil, 'crate_any', { { 0, 0, { 78 } } }, { name = 'crate' }); add(nil, 'crates_any', { { 0, 0, { 93 } } }, { name = 'crate' })
  -- (Bill's laboratory draws the same tube on its planks)
  local bill = { name = 'clonetube', model = 'clonetube', anyFloor = true, secondary = { C8C }, match = {}, claim = {}, origin = { 0, 0 } }
  for y, row in ipairs({ { 712, 713, 714 }, { 720, 721, 722 }, { 728, 729, 730 }, { 736, 737, 738 } }) do for x, id in ipairs(row) do
    bill.match[#bill.match + 1] = { x - 1, y - 1, { id } }; bill.claim[#bill.claim + 1] = { x - 1, y - 1, { id } }
  end end
  table.insert(L, 1, bill)
  local tube = { name = 'clonetube', model = 'clonetube', anyFloor = true, secondary = { C8C }, match = {}, claim = {}, origin = { 0, 0 } }
  for y, row in ipairs({ { { 712 }, { 713 }, { 714 } }, { { 720 }, { 721 }, { 722 } }, { { 753, 741 }, { 729 }, { 742, 754 } }, { { 732, 749, 750, 752 }, { 733 }, { 735, 734, 750 } } }) do
    for x, ids in ipairs(row) do
      if y < 4 or x == 2 then tube.match[#tube.match + 1] = { x - 1, y - 1, ids } end
      if y < 3 or x == 2 or y == 3 then tube.claim[#tube.claim + 1] = { x - 1, y - 1, ids } end
    end
  end
  table.insert(L, 1, tube)
  return L
end

-- the banquet tables, after the ordinary ones (which are drawn with the same tiles)
function F.late()
  local L = {}
  local function add(id, dy, near)
    local c = { { 0, 0, { id } } }; local m = { c[1] }
    if dy then m[2] = { 0, dy, near } end
    L[#L + 1] = { name = 'furniture', model = 'banquet_' .. id, anyFloor = true, home = 'walk', match = m, claim = c, origin = { 0, 0 } }
  end
  for i, mid in ipairs({ 197, 215, 199 }) do add(mid); add(({ 72, 207, 73 })[i], 1, { mid }); add(({ 190, 191, 183 })[i], -1, { mid }) end
  -- the strip of planks in front of the gap between two halves of a bedroom floor (02D4C74): blocked, it rose with the wall behind the gap
  local c = { { 0, 0, { 640 } } }
  L[#L + 1] = { name = 'floorstrip', flat = true, shut = true, anyFloor = true, secondary = { '02D4C74' }, match = c, claim = c, origin = { 0, 0 } }
  return L
end

-- the stones, for the second outdoor sheet: `rock` rows lie on the mountain's terraces, the others on the sand
function F.stones()
  local S, L = { '02D5064' }, {}
  local function add(name, model, bank, home, cells)
    L[#L + 1] = { name = name, model = model, bank = bank, rock = bank and model and true or nil, home = home, anyFloor = true, secondary = S, match = cells, claim = cells, origin = { 0, 0 } }
  end
  local function row(a, b, c) return { { 0, 0, { a } }, { 1, 0, { b } }, { 2, 0, { c } } } end
  local top, face = { lift = 7, mesa = 24, mt = 14 }, { lift = 7, mesa = 24, mt = 22 }
  add('mesarock', 'monument', top, nil, row(838, 839, 846)); add('mesarock', 'monument_beast', top, nil, row(840, 841, 842))
  add('mesarock', nil, top, nil, row(843, 844, 845)); add('mesarock', nil, top, nil, row(847, 822, 848))
  add('mesarock', nil, face, nil, row(836, 822, 837)); add('mesarock', nil, face, nil, row(824, 825, 826)); add('mesarock', nil, face, nil, row(832, 833, 834))
  add('monument', 'monument', nil, 145, row(829, 830, 831))
  for _, id in ipairs({ 813, 814, 815, 821, 822, 823 }) do add('sand', 'nothing', nil, 145, { { 0, 0, { id } } }) end
  return L
end
return F
