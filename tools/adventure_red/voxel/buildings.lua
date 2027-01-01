-- tools/adventure_red/voxel/buildings.lua
-- KANTO'S ONE-OFF BUILDINGS: the ones only one or two towns have, which the volume pass raised cell by cell into broken heaps.
-- list  = the drawing's metatile ids (0 = not part of it: open ground, a bush), read by setpiece_patterns.lua (where they stand) and
--         by gen_setpieces.lua (what they wear)
-- home  = the ground they are drawn on
-- build = their models.  Everything is measured in the drawing's own pixels; `v` is a row of the drawing.  Unlike the older
--         buildings they are closed behind as well: the free camera walks round them.
local function grid(from, w, h, swap)
  local o = {}
  for y = 0, h - 1 do o[y + 1] = {}; for x = 0, w - 1 do local id = from + y * 8 + x; o[y + 1][x + 1] = swap and swap[id] or id end end
  return o
end
local M = {}
local SHAFT, SHAFT2, SHAFT3 = { 710, 713, 714, 715, 716, 711 }, { 828, 713, 714, 715, 716, 829 }, { 830, 713, 714, 715, 716, 831 }
local function tower(shaft)
  local r = { { 0, 672, 673, 674, 675, 676, 677, 0 }, { 0, 680, 681, 682, 683, 684, 685, 0 }, { 0, 688, 689, 690, 691, 692, 693, 0 },
              { 0, 696, 697, 698, 699, 700, 701, 0 }, { 0, 704, 705, 706, 707, 708, 709, 0 } }
  for _, s in ipairs(shaft) do r[#r + 1] = { 0, s[1], s[2], s[3], s[4], s[5], s[6], 0 } end
  for _, s in ipairs({ { 719, 712, 713, 714, 715, 716, 717, 718 }, { 727, 720, 721, 730, 731, 724, 725, 726 }, { 735, 728, 729, 730, 731, 732, 733, 734 },
                       { 743, 736, 737, 738, 739, 740, 741, 742 }, { 751, 744, 746, 747, 747, 748, 745, 750 }, { 759, 753, 754, 762, 763, 756, 753, 758 } }) do r[#r + 1] = s end
  return r
end
local function silph(n)
  local r = { { 712, 713, 714, 715, 716, 717, 718, 761, 719 }, { 720, 721, 722, 723, 724, 725, 726, 721, 727 }, { 728, 729, 730, 723, 724, 725, 734, 729, 735 },
              { 736, 737, 738, 739, 740, 741, 742, 729, 743 }, { 744, 745, 746, 747, 748, 749, 750, 776, 751 } }
  for _ = 1, n do r[#r + 1] = { 752, 753, 754, 755, 756, 757, 757, 784, 759 } end
  r[#r + 1] = { 760, 753, 762, 763, 764, 765, 766, 784, 767 }; r[#r + 1] = { 768, 769, 770, 771, 8, 771, 773, 774, 775 }
  return r
end
local function saffron(n)
  local r = { { 777, 778, 778, 782 }, { 672, 673, 673, 674 }, { 680, 681, 681, 682 }, { 688, 689, 689, 690 } }
  for _ = 1, n do r[#r + 1] = { 696, 697, 698, 699 } end
  r[#r + 1] = { 704, 71, 706, 707 }
  return r
end
M.list = {
  { name = 'b_redhall', secondary = '02D4AF4', home = 1, win = { { 730, 731, 734, 734, 734, 734, 732, 733 }, { 738, 739, 741, 741, 741, 741, 740, 742 }, { 746, 747, 748, 748, 748, 748, 748, 750 }, { 754, 71, 756, 757, 757, 757, 757, 758 } } },
  { name = 'b_teal', secondary = '02D4AF4', home = 1, win = grid(682, 4, 4, { [707] = 71 }) },
  { name = 'b_shutter', secondary = '02D4AF4', home = 1, win = { { 760, 761, 761, 761, 763 }, { 768, 769, 769, 769, 771 }, { 776, 777, 778, 779, 780 }, { 784, 785, 786, 787, 788 }, { 792, 793, 71, 795, 796 } } },
  { name = 'b_power', secondary = '02D4AF4', home = 1, win = { { 808, 781, 809, 781, 809, 781, 809, 781, 812 }, { 816, 789, 817, 789, 817, 789, 817, 789, 820 }, { 824, 825, 826, 817, 817, 817, 817, 827, 828 },
      { 832, 833, 834, 834, 834, 834, 834, 835, 836 }, { 840, 841, 842, 818, 842, 842, 842, 843, 844 }, { 848, 849, 850, 71, 850, 850, 850, 851, 852 } } },
  { name = 'b_stack', secondary = '02D4AF4', home = 1, win = { { 829 }, { 845 }, { 837 }, { 845 }, { 853 } } },
  { name = 'b_purple', secondary = '02D4B0C', home = 1, win = { { 641, 642, 642, 643 }, { 649, 650, 650, 651 }, { 657, 658, 659, 660 }, { 665, 666, 667, 668 } } },
  { name = 'b_tower', secondary = '02D4B0C', home = 1, win = tower({ SHAFT, SHAFT }) },
  { name = 'b_tower7', secondary = '02D4B0C', home = 1, win = tower({ SHAFT, SHAFT2, SHAFT2, SHAFT3, SHAFT3, SHAFT2, SHAFT3 }), tall = 100 },
  { name = 'b_tower12', secondary = '02D4B0C', home = 1, win = tower({ SHAFT, SHAFT, SHAFT, SHAFT, SHAFT, SHAFT, SHAFT2, SHAFT2, SHAFT3, SHAFT3, SHAFT2, SHAFT3 }), tall = 124 },
  { name = 'b_canopy', secondary = '02D4B0C', home = 1, win = { { 779, 780, 780, 780, 781 }, { 776, 777, 777, 777, 778 }, { 0, 768, 775, 769, 0 }, { 0, 768, 774, 769, 0 }, { 0, 768, 0, 769, 0 } } },
  { name = 'b_orange', secondary = '02D4B24', home = 1, win = grid(644, 4, 4, { [669] = 71, [655] = 669 }) },
  -- (the same shop where a ridge stands behind it, with its door and with a window in the door's place)
  { name = 'b_orange', secondary = '02D4B24', home = 1, win = { { 684, 685, 686, 687 }, { 652, 653, 654, 655 }, { 660, 661, 662, 663 }, { 668, 71, 670, 671 } } },
  { name = 'b_orange_shut', secondary = '02D4B24', home = 1, win = { { 684, 685, 686, 687 }, { 652, 653, 654, 655 }, { 697, 698, 699, 663 }, { 692, 693, 694, 671 } } },
  { name = 'b_tent', secondary = '02D4B24', home = 1, win = grid(640, 4, 5, { [642] = 728 }) },
  { name = 'b_van', secondary = '02D4B24', win = { { 741, 742, 743 }, { 749, 750, 751 } } },
  { name = 'b_van', secondary = '02D4B24', win = { { 744, 742, 745 }, { 752, 753, 754 } } },
  { name = 'b_blimp', secondary = '02D4B24', win = { { 746, 747, 748, 759 }, { 755, 756, 757, 758 } }, water = true },
  { name = 'b_gable', secondary = '02D4B54', home = 1, win = { { 675, 676, 677, 0 }, { 683, 684, 685, 686 }, { 691, 692, 693, 694 }, { 699, 700, 701, 702 }, { 707, 71, 709, 710 } } },
  { name = 'b_dojo', secondary = '02D4AC4', home = 1, win = { { 752, 753, 753, 753, 753, 753, 758 }, { 752, 753, 753, 753, 753, 753, 758 }, { 752, 753, 753, 753, 753, 753, 758 }, { 752, 753, 753, 753, 753, 753, 758 },
      { 760, 761, 762, 763, 763, 765, 766 }, { 768, 769, 770, 771, 772, 773, 774 }, { 0, 777, 778, 779, 780, 781, 0 }, { 0, 785, 786, 787, 788, 789, 0 } } },
  { name = 'b_museum', secondary = '02D4ADC', home = 321, win = { { 0, 691, 692, 692, 692, 692, 692, 692, 692, 693, 0 }, { 704, 699, 700, 700, 700, 700, 700, 700, 700, 701, 706 }, { 712, 707, 708, 708, 708, 708, 708, 708, 708, 709, 714 },
      { 694, 715, 716, 716, 716, 716, 716, 716, 716, 717, 695 }, { 720, 721, 721, 721, 721, 721, 721, 721, 721, 721, 722 }, { 728, 729, 729, 729, 730, 731, 732, 729, 729, 729, 733 },
      { 736, 737, 737, 737, 738, 739, 740, 737, 737, 737, 741 }, { 0, 0, 0, 0, 723, 724, 725, 0, 0, 0, 0 } } },
  { name = 'b_lab', secondary = '02D4B6C', home = 1, win = { { 644, 645, 646, 647, 663, 648 }, { 657, 658, 659, 660, 661, 662 }, { 665, 666, 667, 668, 669, 670 }, { 673, 674, 675, 676, 677, 678 }, { 681, 682, 683, 684, 685, 686 }, { 689, 690, 691, 71, 693, 694 } } },
  { name = 'b_league', secondary = '02D4B84', home = 1, win = { { 640, 641, 642, 643, 644, 645, 646, 647, 697, 698, 699 }, { 648, 649, 650, 651, 652, 653, 654, 655, 705, 706, 707 }, { 656, 657, 658, 659, 660, 661, 662, 663, 713, 714, 715 },
      { 664, 665, 666, 667, 667, 669, 670, 670, 721, 722, 723 }, { 672, 673, 674, 675, 676, 677, 678, 679, 729, 673, 731 }, { 680, 681, 682, 683, 684, 685, 686, 687, 737, 738, 739 }, { 0, 689, 690, 691, 692, 8, 694, 695, 745, 746, 0 } } },
  { name = 'b_saffron1', secondary = '02D4B9C', home = 650, win = saffron(1) },
  { name = 'b_saffron2', secondary = '02D4B9C', home = 650, win = saffron(2) },
  { name = 'b_saffron3', secondary = '02D4B9C', home = 650, win = saffron(3) },
  { name = 'b_timber', secondary = '02D4B9C', home = 650, win = { { 0, 0, 779, 780, 781, 0, 0 }, { 785, 786, 787, 788, 789, 790, 791 }, { 793, 794, 795, 796, 797, 798, 799 }, { 801, 802, 803, 804, 805, 806, 807 }, { 809, 810, 811, 812, 813, 814, 815 }, { 817, 818, 819, 820, 821, 822, 823 } } },
  { name = 'b_silph', secondary = '02D4B9C', home = 1, rowHome = true, win = silph(6) },
  { name = 'b_silph2', secondary = '02D4B9C', home = 1, win = { { 792, 800, 808, 816, 826, 825, 824 }, { 827, 722, 723, 724, 725, 726, 828 }, { 728, 730, 723, 724, 725, 734, 735 }, { 736, 738, 739, 740, 741, 742, 743 },
      { 744, 746, 747, 748, 749, 750, 751 }, { 752, 754, 755, 756, 757, 757, 759 }, { 760, 762, 763, 764, 765, 766, 767 }, { 768, 770, 771, 8, 771, 773, 775 } } },
  -- (Shangjuan Island's, standing on open grass; one of them has a door.  New ones go last: building_edges.lua counts places in this list)
  { name = 'b_purple', secondary = '02D4B0C', home = 2, win = { { 851, 852, 852, 853 }, { 649, 650, 650, 651 }, { 657, 658, 659, 660 }, { 823, 666, 667, 831 } } },
  { name = 'b_purple_door', secondary = '02D4B0C', home = 2, win = { { 851, 852, 852, 853 }, { 649, 650, 650, 651 }, { 657, 658, 659, 660 }, { 823, 214, 667, 831 } } },
}

function M.build(E)
  local newModel, V, sheet3, sheet4, band, lid, box, both, lathe = E.newModel, E.V, E.sheet3, E.sheet4, E.band, E.lid, E.box, E.both, E.lathe
  local W = {}
  for _, b in ipairs(M.list) do if not W[b.name] then
    local w = {}
    for y, r in ipairs(b.win) do w[y] = {}; for x, id in ipairs(r) do w[y][x] = id == 0 and 1 or id end end
    W[b.name] = w
  end end
  local function start(name, title) local w = W[name]; return newModel('adventure red ' .. title, #w[1], #w, w) end
  local function lerp(a, b, t) return a + (b - a) * t end
  -- a wall from (ax,az) to (bx,bz) wearing the piece of art a = { u0, u1, v0, v1 } again and again along it
  local function run(m, ax, az, bx, bz, y0, y1, a)
    local len = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2); local n = math.max(1, math.floor(len / math.max(3, a[5] or math.abs(a[2] - a[1])) + 0.5))
    for i = 0, n - 1 do local s, t = i / n, (i + 1) / n
      sheet4(m, V(lerp(ax, bx, s), y1, lerp(az, bz, s), a[1], a[3]), V(lerp(ax, bx, t), y1, lerp(az, bz, t), a[2], a[3]),
                V(lerp(ax, bx, t), y0, lerp(az, bz, t), a[2], a[4]), V(lerp(ax, bx, s), y0, lerp(az, bz, s), a[1], a[4]))
    end
  end
  -- the walls of a building with its corners cut by `c` (0 = square): `f` = the art of the front { u0, u1, v0, v1 }, `s` = of the rest
  local function walls(m, x0, x1, z0, z1, y0, y1, c, f, s)
    m.mid = { (x0 + x1) / 2, (z0 + z1) / 2 }
    local function u(x) return lerp(f[1], f[2], (x - x0) / (x1 - x0)) end
    local function front(ax, az, bx, bz) sheet4(m, V(ax, y1, az, u(ax), f[3]), V(bx, y1, bz, u(bx), f[3]), V(bx, y0, bz, u(bx), f[4]), V(ax, y0, az, u(ax), f[4])) end
    front(x0 + c, z1, x1 - c, z1)
    if c > 0 then front(x0, z1 - c, x0 + c, z1); front(x1 - c, z1, x1, z1 - c); run(m, x0, z0 + c, x0 + c, z0, y0, y1, s); run(m, x1, z0 + c, x1 - c, z0, y0, y1, s) end
    run(m, x0, z1 - c, x0, z0 + c, y0, y1, s); run(m, x1, z1 - c, x1, z0 + c, y0, y1, s); run(m, x1 - c, z0, x0 + c, z0, y0, y1, s)
  end
  -- a roof out of rings going up and in: each { y, inset, [cut], [front], [back] }; seen from above it is the drawing, uv(x, z, y)
  local function roof(m, x0, x1, z0, z1, rings, uv)
    m.mid = { (x0 + x1) / 2, (z0 + z1) / 2 }
    local prev
    for _, r in ipairs(rings) do
      local y, i, c = r[1], r[2], r[3] or 0
      local a, b, d, e = x0 + i, x1 - i, z0 + (r[5] or i), z1 - (r[4] or i)
      local pts = c > 0 and { { a, e - c }, { a + c, e }, { b - c, e }, { b, e - c }, { b, d + c }, { b - c, d }, { a + c, d }, { a, d + c } } or { { a, e }, { b, e }, { b, d }, { a, d } }
      local ring = {}
      for k, p in ipairs(pts) do local u, v = uv(p[1], p[2], y, r); ring[k] = V(p[1], y, p[2], u, v) end
      if prev and #prev == #ring then band(m, prev, ring) end
      prev = ring
    end
    lid(m, prev)
  end
  -- a flat roof of the drawing's rows v0 (behind) .. v1 (in front)
  local function plan(z0, z1, v0, v1, u0, u1) return function(x, z) return math.min(u1 or 1e4, math.max(u0 or 0, x)), lerp(v0, v1, math.min(1, math.max(0, (z - z0) / (z1 - z0)))) end end
  -- an outline across the front, { x, y } from left to right, run back from z1 to z0 as a roof; its walls below it, front and back
  local function vault(m, pts, z0, z1, uv)
    for i = 1, #pts - 1 do local p, q = pts[i], pts[i + 1]
      local function P(x, y, z) local u, v = uv(x, y, z); return V(x, y, z, u, v) end
      sheet4(m, P(p[1], p[2], z1), P(q[1], q[2], z1), P(q[1], q[2], z0), P(p[1], p[2], z0))
    end
  end
  local function under(m, pts, y0, z, uv)
    for i = 1, #pts - 1 do local p, q = pts[i], pts[i + 1]
      local function P(x, y) local u, v = uv(x, y); return V(x, y, z, u, v) end
      sheet4(m, P(p[1], p[2]), P(q[1], q[2]), P(q[1], y0), P(p[1], y0))
    end
  end
  local B = {}
  -- CERULEAN'S long red hall and its small teal houses: a roof of long planks, rounded front to back and hipped at both ends
  local function planked(name, title, w, xl, xr, xw0, xw1, ve, vw, side)
    local m = start(name, title)
    walls(m, xw0, xw1, 7, 50, 0, 63 - vw, 0, { xw0, xw1, vw, 63 }, side)
    local H = 63 - vw
    local uv = plan(3, 54, 2, ve - 1.5, xl + 1, xr - 1)
    roof(m, xl, xr, 3, 54, { { H - 4, 0 }, { H - 1, 0 }, { H + 5, 4 }, { H + 9, 9 }, { H + 11, 15 } }, uv)
    return m
  end
  B.b_redhall = function() return planked('b_redhall', 'red hall', 128, 3, 125, 5, 123, 36, 36, { 5.5, 10, 37, 62, 9 }) end
  B.b_teal = function() return planked('b_teal', 'teal house', 64, 3, 61, 6, 58, 34, 37, { 53, 57.5, 37, 62, 8 }) end
  -- its shop behind a rolled shutter
  B.b_shutter = function()
    local m = start('b_shutter', 'shutter shop')
    walls(m, 10, 69, 8, 66, 0, 43, 3, { 10, 69, 37, 79 }, { 61, 66, 40, 77, 10 })
    roof(m, 9, 70, 7, 67, { { 42, 0, 3 }, { 47, 0, 3 }, { 47, 3, 2 }, { 45, 4, 2 } }, function(x, z, y, r) local u, v = plan(7, 67, 4, 36, 11, 68)(x, z); if y == 42 then v = 37 end; return u, v end)
    box(m, 20, 60, 21, 26, 66, 72, { 20, 59, 52, 60 }, { 22, 57, 52.5, 57 }, { 21, 22, 53, 59 })
    return m
  end
  -- THE POWER PLANT: glass front between two blocks set back, a tiled roof with a green rim and four chimneys
  B.b_power = function()
    local m = start('b_power', 'power plant'); m.mid = { 71.5, 45 }
    local H = 38
    local out = { { 1, 66 }, { 8, 73 }, { 23, 73 }, { 31, 82 }, { 111, 82 }, { 119, 73 }, { 134, 73 }, { 142, 66 }, { 142, 12 }, { 134, 5 }, { 8, 5 }, { 1, 12 } }
    local art = { { 2, 8, 50, 86 }, { 8, 23, 52, 88 }, { 23, 31, 57, 95 }, { 31, 111, 60, 95 }, { 111, 119, 57, 95 }, { 119, 134, 52, 88 }, { 134, 141, 50, 86 } }
    for i, p in ipairs(out) do local q = out[i % #out + 1]
      local a = art[i]
      if a then sheet4(m, V(p[1], H, p[2], a[1], a[3]), V(q[1], H, q[2], a[2], a[3]), V(q[1], 0, q[2], a[2], a[4]), V(p[1], 0, p[2], a[1], a[4]))
      else run(m, p[1], p[2], q[1], q[2], 0, H, { 8, 22, 53, 87 }) end
    end
    local function ring(y, k, v, dx) local r = {}
      for i, p in ipairs(out) do r[i] = V(71.5 + (p[1] - 71.5) * (1 - k / 71), y, 43 + (p[2] - 43) * (1 - k / 40), 40 + (i % 3) * 8 + (dx or 0), v) end return r end
    band(m, ring(H, -1.5, 58.5), ring(H + 5, -1.5, 54)); band(m, ring(H + 5, -1.5, 53.5), ring(H + 5, 4, 50.5)); band(m, ring(H + 5, 4, 50), ring(H + 2, 5, 49.2))
    -- the tiles: rows 33..49 of the drawing, clear of the chimneys, laid again and again
    for z = 0, 4 do local a, b = 9 + z * 13.4, 9 + (z + 1) * 13.4
      local x0, x1 = z == 4 and 28 or 7, z == 4 and 115 or 136
      for x = 0, 3 do local s, t = lerp(x0, x1, x / 4), lerp(x0, x1, (x + 1) / 4)
        sheet4(m, V(s, H + 2.2, a, 40, 34.2), V(t, H + 2.2, a, 40 + (t - s), 34.2), V(t, H + 2.2, b, 40 + (t - s), 47.8), V(s, H + 2.2, b, 40, 47.8)) end end
    for _, c in ipairs({ 23.5, 55.5, 87.5, 119.5 }) do
      box(m, c - 7, c + 7, H, H + 6, 16, 30, { 17, 30, 25, 31 }, { 17, 30, 25, 29 }, { 17, 30, 25, 31 })
      box(m, c - 5, c + 5, H + 6, H + 25, 18, 28, { 18.5, 28.5, 5, 25 }, { 19, 28, 4, 12 }, { 18.5, 28.5, 5, 25 })
    end
    return m
  end
  B.b_stack = function()
    local m = start('b_stack', 'power plant chimney')
    for _, s in ipairs({ { 11.5, 38, 26, 8 }, { 43.5, 78, 66, 12 } }) do
      box(m, 1.5, 14.5, 0, s[4], s[3], s[3] + 12, { 1.5, 14.5, s[2] - s[4], s[2] }, { 2, 14, s[2] - s[4], s[2] - s[4] + 3 }, { 2, 14, s[2] - s[4], s[2] })
      box(m, 4, 12, s[4], s[2] - s[1], s[3] + 2, s[3] + 10, { 4, 12, s[1], s[2] - s[4] }, { 5, 11, s[1] + 0.5, s[1] + 3 }, { 4, 12, s[1], s[2] - s[4] })
    end
    return m
  end
  -- a flat roof with a high rim round a sunk deck (Lavender's purple houses, Saffron's yellow ones)
  local function decked(m, x0, x1, z0, z1, H, rim, uvrim, fascia, deck, w)
    roof(m, x0, x1, z0, z1, { { H, 0 }, { H + rim, 0 } }, function(x, z, y) return x, y == H and fascia[2] or fascia[1] end)
    m.tris[#m.tris], m.tris[#m.tris - 1], m.tris[#m.tris - 2], m.tris[#m.tris - 3] = nil, nil, nil, nil
    while #m.tris > 0 do local t, flat = m.tris[#m.tris], true; for i = 1, 3 do if t[i][2] ~= H + rim then flat = false end end; if not flat then break end; m.tris[#m.tris] = nil end
    m.mid = { (x0 + x1) / 2, (z0 + z1) / 2 }
    local Y = H + rim
    local function P(x, z, y) local u, v = uvrim(x, z); return V(x, y, z, u, v) end
    local o, i = { P(x0, z1, Y), P(x1, z1, Y), P(x1, z0, Y), P(x0, z0, Y) }, { P(x0 + w, z1 - w, Y), P(x1 - w, z1 - w, Y), P(x1 - w, z0 + w, Y), P(x0 + w, z0 + w, Y) }
    band(m, o, i)
    local function D(x, z) return V(x, Y - 4, z, lerp(deck[1], deck[2], (x - x0 - w) / (x1 - x0 - 2 * w)), lerp(deck[3], deck[4], (z - z0 - w) / (z1 - z0 - 2 * w))) end
    sheet4(m, D(x0 + w, z1 - w), D(x1 - w, z1 - w), D(x1 - w, z0 + w), D(x0 + w, z0 + w))
    for k = 1, 4 do local a, b = i[k], i[k % 4 + 1]; both(m, a, b, { b[1], Y - 4, b[3], b[4], b[5] }); both(m, a, { b[1], Y - 4, b[3], b[4], b[5] }, { a[1], Y - 4, a[3], a[4], a[5] }) end
  end
  for _, name in ipairs({ 'b_purple', 'b_purple_door' }) do B[name] = function()
    local m = start(name, 'purple house')
    walls(m, 2, 62, 6, 50, 0, 20, 0, { 2, 62, 48, 63 }, { 13, 28, 48.5, 63 })
    decked(m, 0.5, 63.5, 4, 53, 19, 9, plan(4, 53, 3, 41, 2, 62), { 42, 47.5 }, { 8, 55, 14, 33 }, 7)
    return m
  end end
  for n = 1, 3 do
    local name = 'b_saffron' .. n
    B[name] = function()
      local m = start(name, 'yellow flats, ' .. n); local base = 80 + 16 * n; local zf = base - 14; local H = base - 63
      walls(m, 0.5, 63, 18, zf, 0, H, 0, { 0.5, 63, 63, base - 1 }, { 1, 7, 64, base - 1, 8 })
      -- (behind: the bands of windows, without the door)
      m.mid = { 32, 50 }
      for f = 0, n - 1 do sheet4(m, V(55, H - f * 16 - 1, 17.6, 9, 64.5), V(9, H - f * 16 - 1, 17.6, 54, 64.5), V(9, H - f * 16 - 17, 17.6, 54, 79.5), V(55, H - f * 16 - 17, 17.6, 9, 79.5)) end
      decked(m, 0, 64, 16, zf + 3, H - 1, 10, plan(16, zf + 3, 12, 52, 1, 62), { 53, 61.5 }, { 9, 54, 19, 49 }, 8)
      return m
    end
  end
  -- THE POKEMON TOWER: a dark hall, the shaft with its floors standing on it, a green eight-sided cap, a dome and two dishes
  local function ghost(name, tall)
    return function()
      local m = start(name, 'tower'); local rows = #W[name]; local zf = rows * 16 - 14; local o = (rows - 13) * 16
      box(m, 1, 127, 0, 24, zf - 92, zf, { 1, 127, 183 + o, 206 + o }, { 2, 126, 170 + o, 181 + o }, { 2, 40, 183 + o, 206 + o })
      m.mid = { 64, zf - 46 }; run(m, 127, zf - 92, 1, zf - 92, 0, 24, { 2, 40, 183 + o, 206 + o })
      -- its pale parapet
      for _, s in ipairs({ { 1, 5, zf - 92, zf }, { 123, 127, zf - 92, zf }, { 5, 123, zf - 4, zf } }) do box(m, s[1], s[2], 24, 27, s[3], s[4], { s[1], math.min(s[2], s[1] + 60), 177 + o, 181 + o }, { s[1], math.min(s[2], s[1] + 60), 177 + o, 181 + o }, { 8, 60, 177 + o, 181 + o }) end
      box(m, 41, 87, 13, 24, zf, zf + 5, { 42, 86, 183 + o, 191 + o }, { 44, 84, 183.5 + o, 186 + o }, { 43, 44, 184 + o, 190 + o })
      local x0, x1, z0, z1, top = 20, 107, zf - 86, zf - 18, 24 + tall
      -- floors are 16 rows of the drawing apart
      local y = 24
      while y < top - 0.5 do local h = math.min(16, top - y); walls(m, x0, x1, z0, z1, y, y + h, 14, { x0, x1, 96 - h * 0.98, 95.8 }, { 41, 73, 96 - h * 0.98, 95.8 }); y = y + 16 end
      roof(m, x0 - 3, x1 + 3, z0 - 3, z1 + 3, { { top - 1, 0, 14 }, { top + 8, 0, 14 }, { top + 9, 5, 13 }, { top + 6, 8, 12 } }, function(x, z, yy)
        if yy == top - 1 then return 40 + (x % 40), 78 elseif yy == top + 8 then return 40 + (x % 40), 66 elseif yy == top + 9 then return math.min(105, math.max(22, x)), 62.5 end
        return 27 + (x + z) % 7, 24 + (z - z0) * 0.25 end)
      local cz = (z0 + z1) / 2 - 2
      lathe(m, 64, cz, { { top + 5, 27 }, { top + 14, 26.5 }, { top + 21, 23 }, { top + 27, 16 }, { top + 31, 7 }, { top + 32, 0 } }, 14, function(x) return 64 + (x - 64) * 0.85 end, function(yy) return math.max(13, math.min(40, 40 - (yy - top - 5))) end)
      for _, c in ipairs({ 41, 86 }) do
        -- a dish looks up and to the front: a shallow bowl on a foot
        local cy, z = top + 17, z1 - 9
        box(m, c - 2, c + 2, top + 5, cy, z - 6, z - 2, { 40, 43, 58, 61 }, { 40, 43, 58, 60 }, { 40, 43, 58, 61 })
        local rim, N = {}, 12
        for i = 0, N - 1 do local t = i / N * 2 * math.pi; rim[i + 1] = V(c + 12 * math.cos(t), cy + 9 * math.sin(t), z + 4 - 7 * math.sin(t), c + 11 * math.cos(t), 51 - 11 * math.sin(t)) end
        local hub = V(c, cy - 2, z - 2, c, 51)
        for i = 1, N do both(m, hub, rim[i], rim[i % N + 1]) end
      end
      return m
    end
  end
  B.b_tower, B.b_tower7, B.b_tower12 = ghost('b_tower', 74), ghost('b_tower7', 96), ghost('b_tower12', 112)
  -- the roof on three poles beside Route 10's ridge
  B.b_canopy = function()
    local m = start('b_canopy', 'canopy')
    for _, p in ipairs({ { 17, 72, 32 }, { 58, 72, 32 }, { 32, 44, 32 } }) do box(m, p[1], p[1] + 4, 0, 48, p[2], p[2] + 4, { p[1], p[1] + 4, 32, 58 }, { p[1], p[1] + 4, 33, 35 }, { p[1], p[1] + 4, 32, 58 }) end
    roof(m, 1, 79, 38, 80, { { 47, 1, 9 }, { 50, 0, 9 }, { 54, 1, 9 }, { 57, 6, 6 } }, function(x, z, y) local u = math.min(74, math.max(6, x)); if y == 47 then return u, 29 elseif y == 50 then return u, 25 elseif y == 54 then return u, 17 end; return math.min(66, math.max(12, x)), 9.5 + (z - 38) * 0.08 end)
    sheet4(m, V(10, 47, 39, 20, 24), V(70, 47, 39, 60, 24), V(70, 47, 79, 60, 25), V(10, 47, 79, 20, 25))
    return m
  end
  -- VERMILION: the striped shop whose roof slides down one side, with its round-the-corner window; and the house under a green tent
  local function striped(name) return function()
    local m = start(name, 'striped shop'); m.mid = { 32, 28 }
    local ZF, Z0 = 50, 4
    local top = { { 1, 27 }, { 38, 27 }, { 63, 9 } }
    under(m, { { 2, 26 }, { 38, 26 }, { 61, 9.5 } }, 0, ZF, function(x, y) return x, 62 - y * 0.92 end)
    for _, q in ipairs({ { 38, 2 }, { 61, 38 } }) do run(m, q[1], Z0 + 3, q[2], Z0 + 3, 0, q[1] == 38 and 26 or 9.5, { 4, 14, 41, 61 }) end
    under(m, { { 38, 26 }, { 61, 9.5 } }, 0, Z0 + 3, function(x) return 4 + (x - 38) * 0.4, 50 end)
    run(m, 2, Z0 + 3, 2, ZF, 0, 26, { 4, 14, 41, 61 }); run(m, 61, Z0 + 3, 61, ZF, 0, 9.5, { 51, 60, 52, 61 })
    vault(m, top, Z0, ZF + 4, function(x, y, z)
      if x <= 38 then return math.max(2.5, x), lerp(4, 33, (z - Z0) / (ZF + 4 - Z0)) end
      return math.min(62, x), math.min(54, 60 - y - (ZF + 4 - z) * 0.1) end)
    -- its thick front edge
    for i = 1, 2 do local p, q = top[i], top[i + 1]
      local function e(x) return x <= 38 and 34 or 34 + (x - 38) * 0.86 end
      for _, z in ipairs({ ZF + 4, Z0 }) do sheet4(m, V(p[1], p[2], z, math.max(2, p[1]), e(p[1])), V(q[1], q[2], z, math.min(62, q[1]), e(q[1])), V(q[1], q[2] - 5, z, math.min(62, q[1]), e(q[1]) + 4), V(p[1], p[2] - 5, z, math.max(2, p[1]), e(p[1]) + 4)) end
    end
    sheet4(m, V(1, 27, Z0, 2, 10), V(1, 27, ZF + 4, 3, 30), V(1, 22, ZF + 4, 3, 36), V(1, 22, Z0, 2, 36))
    box(m, 37, 57, 12, 31, 14, 42, { 38, 55, 26, 30 }, { 38.5, 54.5, 9, 25 }, { 57, 60, 17, 29 })
    box(m, 14, 34, 18, 22, ZF, ZF + 7, { 14, 34, 41, 46 }, { 15, 33, 41, 43 }, { 15, 17, 41, 45 })
    return m
  end end
  B.b_orange, B.b_orange_shut = striped('b_orange'), striped('b_orange_shut')
  B.b_tent = function()
    local m = start('b_tent', 'house under a green tent')
    walls(m, 2, 61, 8, 66, 0, 23, 0, { 2, 61, 57, 79 }, { 24, 28, 62, 79, 7 })
    local x0, x1, z0, z1, cx = 0.5, 62.5, 5, 70, 31
    m.mid = { cx, 38 }
    roof(m, x0, x1, z0, z1, { { 21, 0 }, { 25, 0 } }, function(x, z, y) return math.min(60, math.max(4, x)), y == 21 and 56 or 52.5 end)
    for _ = 1, 4 do m.tris[#m.tris] = nil end
    while #m.tris > 0 do local t, flat = m.tris[#m.tris], true; for i = 1, 3 do if t[i][2] ~= 25 then flat = false end end; if not flat then break end; m.tris[#m.tris] = nil end
    -- four slopes, each the drawing's back slope or front one, up to the white cap
    local A = { V(x0, 25, z1, 2, 53), V(x1, 25, z1, 60, 53), V(x1, 25, z0, 60, 10), V(x0, 25, z0, 2, 10) }
    local Cc = { V(26, 45, 42, 27, 27), V(36, 45, 42, 36, 27), V(36, 45, 32, 36, 17), V(26, 45, 32, 27, 17) }
    band(m, A, Cc); box(m, 26, 36, 44, 47, 32, 42, { 27.5, 35, 24, 27 }, { 27.5, 35, 17, 25 }, { 27.5, 35, 24, 27 })
    return m
  end
  B.b_van = function()
    local m = start('b_van', 'van')
    for _, x in ipairs({ 7, 30 }) do box(m, x, x + 8, 0, 8, 9, 27, { x, x + 8, 24, 31 }, { x + 1, x + 7, 28, 29 }, { x + 2, x + 6, 26, 29 }) end
    box(m, 4, 39, 3, 14, 10, 26, { 4, 39, 18, 28 }, { 12, 36, 4, 11 }, { 8, 15, 20, 27 })
    m.mid = { 24, 18 }
    -- the cabin: its nose leans back
    local function P(x, y, z, u, v) return V(x, y, z, u, v) end
    sheet4(m, P(8, 24, 26, 10, 11.5), P(39, 24, 26, 39, 11.5), P(39, 14, 26, 39, 18.5), P(4, 14, 26, 4.5, 18.5))
    sheet4(m, P(8, 24, 10, 10, 11.5), P(39, 24, 10, 39, 11.5), P(39, 14, 10, 39, 18.5), P(4, 14, 10, 4.5, 18.5))
    sheet4(m, P(8, 24, 10, 6, 6), P(8, 24, 26, 9, 6), P(4, 14, 26, 9, 11), P(4, 14, 10, 6, 11))
    sheet4(m, P(39, 24, 10, 24, 13), P(39, 24, 26, 36, 13), P(39, 14, 26, 36, 18), P(39, 14, 10, 24, 18))
    sheet4(m, P(8, 24, 10, 13, 3.5), P(39, 24, 10, 36, 3.5), P(39, 24, 26, 36, 10.5), P(8, 24, 26, 13, 10.5))
    return m
  end
  -- the airship lying in Vermilion's harbour
  B.b_blimp = function()
    local m = start('b_blimp', 'airship'); m.mid = { 28, 16 }
    local prev
    for _, s in ipairs({ { 1, 1 }, { 4, 6 }, { 10, 10 }, { 18, 13 }, { 30, 13 }, { 40, 10 }, { 50, 6 }, { 57, 2.5 } }) do
      local ring = {}
      for i = 0, 11 do local t = (i + 0.5) / 12 * 2 * math.pi; local y, z = 9 + s[2] * math.sin(t), 16 + s[2] * math.cos(t); ring[i + 1] = V(s[1], y, z, math.max(1.5, s[1]), 17 - (s[2] * 0.86) * math.sin(t)) end
      if prev then for i = 1, 12 do local j = i % 12 + 1; m.mid = { (prev[1][1] + s[1]) / 2, 16 }; local a, b, c, d = prev[i], prev[j], ring[j], ring[i]
        local cy = (a[2] + c[2]) / 2 - 9
        if cy < 0 then m.add(a, c, b); m.add(a, d, c); m.add(a, b, c); m.add(a, c, d) else sheet4(m, a, b, c, d) end end end
      prev = ring
    end
    for _, f in ipairs({ { 0, 1 }, { 0, -1 }, { 1, 0 } }) do
      local function F(x, r, u, v) return V(x, 9 + f[1] * r, 16 + f[2] * r, u, v) end
      both(m, F(46, 4, 52, 8), F(60, 3, 60, 8), F(62, 14, 62, 13)); both(m, F(46, 4, 52, 8), F(62, 14, 62, 13), F(52, 14, 54, 13))
    end
    return m
  end
  -- FUCHSIA'S HOUSE: the gable looks at the street, a small window built out of the roof's left slope
  B.b_gable = function()
    local m = start('b_gable', 'red gabled house'); m.mid = { 34, 36 }
    local ZF, Z0, Z1 = 66, 8, 71
    local function y(x) return x <= 34 and 20 + (x - 3) * 0.55 or 37 - (x - 34) * 0.55 end
    local wall = { { 8, y(8) - 2 }, { 34, 35 }, { 60, y(60) - 2 } }
    under(m, wall, 0, ZF, function(x, h) return x, 79.5 - h end)
    under(m, wall, 0, Z0 + 4, function(x, h) return 34 + (x % 12), 79.5 - h end)
    run(m, 8, Z0 + 4, 8, ZF, 0, y(8) - 1, { 33, 38, 60, 79, 8 }); run(m, 60, Z0 + 4, 60, ZF, 0, y(60) - 1, { 33, 38, 60, 79, 8 })
    local pts = { { 3, y(3) }, { 34, 37 }, { 63, y(63) } }
    -- both slopes wear the right one: a window is drawn over the left
    vault(m, pts, Z0, Z1, function(x, h, z) local u = x <= 34 and 66 - x or x; u = math.min(61, u); return u, 24 + (u - 34) * 0.5 + (z - Z0) / (Z1 - Z0) * 16 end)
    for _, z in ipairs({ Z0, Z1 }) do for i = 1, 2 do local p, q = pts[i], pts[i + 1]
      local function v(x) return x <= 34 and 60 - (x - 3) * 0.5 or 44 + (x - 34) * 0.5 end
      sheet4(m, V(p[1], p[2], z, p[1] + 0.5, v(p[1])), V(q[1], q[2], z, q[1] - 0.5, v(q[1])), V(q[1], q[2] - 3.5, z, q[1] - 0.5, v(q[1]) + 3), V(p[1], p[2] - 3.5, z, p[1] + 0.5, v(p[1]) + 3)) end end
    box(m, 12, 30, 20, 36, 26, 46, { 30, 38, 45.2, 47 }, { 15.5, 24, 17, 25 }, { 14.5, 20, 31, 41 })
    return m
  end
  -- THE HALL in Viridian's forest: a long green roof, a porch under a round awning
  B.b_dojo = function()
    local m = start('b_dojo', 'green hall')
    walls(m, 8, 103, 6, 98, 0, 40, 0, { 8, 103, 71, 110 }, { 10, 24, 76, 108 })
    roof(m, 3, 108, 1, 102, { { 36, 0 }, { 41, 0 }, { 47, 6 } }, function(x, z, y) return math.min(106, math.max(5, x)), y == 36 and 70 or y == 41 and 65 or lerp(4, 63, (z - 1) / 101) end)
    m.mid = { 55, 104 }
    local arc = {}; for i = 0, 8 do local t = i / 8; arc[i + 1] = { 26 + 59 * t, 31 + 9 * math.sin(math.pi * t) } end
    vault(m, arc, 96, 124, function(x, h, z) return x, math.min(75, 77 + (z - 96) * 0.2) end)
    for i = 1, 8 do local p, q = arc[i], arc[i + 1]; both(m, V(p[1], p[2], 124, 45 + i, 97), V(q[1], q[2], 124, 46 + i, 97), V(q[1], 30, 124, 46 + i, 99)); both(m, V(p[1], p[2], 124, 45 + i, 97), V(q[1], 30, 124, 46 + i, 99), V(p[1], 30, 124, 45 + i, 99)) end
    for _, x in ipairs({ 29, 77 }) do box(m, x, x + 5, 0, 32, 116, 121, { x, x + 5, 96, 122 }, { x, x + 5, 97, 99 }, { x + 1, x + 4, 96, 122 }) end
    sheet4(m, V(24, 0.6, 99, 26, 112), V(87, 0.6, 99, 85, 112), V(87, 0.6, 126, 85, 126), V(24, 0.6, 126, 26, 126))
    return m
  end
  -- PEWTER'S MUSEUM: two long pink roofs, one on the other, and the stone entrance standing out
  B.b_museum = function()
    local m = start('b_museum', 'museum')
    walls(m, 5, 170, 8, 98, 0, 32, 0, { 5, 170, 80, 110 }, { 7, 17, 81, 109 })
    m.mid = { 87, 52 }
    local function side(x, u0, u1) sheet4(m, V(x, 30, 102, u1, 78), V(x, 46, 62, u1, 60), V(x, 46, 10, u0, 40), V(x, 30, 4, u0, 24)) end
    vault(m, { { 1, 0 }, { 173, 0 } }, 0, 0, function() return 1, 20 end)
    local function P(x, y, z, v) return V(x, y, z, math.min(172, math.max(2, x)), v) end
    sheet4(m, P(1, 32, 102, 78), P(173, 32, 102, 78), P(173, 46, 62, 57), P(1, 46, 62, 57))
    sheet4(m, V(20, 46, 62, 22, 60), V(155, 46, 62, 153, 60), V(155, 46, 10, 153, 74), V(20, 46, 10, 22, 74))
    sheet4(m, P(1, 46, 10, 30), P(20, 46, 10, 30), P(20, 46, 62, 57), P(1, 46, 62, 57)); sheet4(m, P(155, 46, 10, 30), P(173, 46, 10, 30), P(173, 46, 62, 57), P(155, 46, 62, 57))
    sheet4(m, P(1, 46, 10, 58), P(173, 46, 10, 58), P(173, 32, 3, 78), P(1, 32, 3, 78))
    side(1, 2, 7); side(173, 167, 172)
    sheet4(m, P(1, 32, 102, 78), P(173, 32, 102, 78), P(173, 29, 102, 79.5), P(1, 29, 102, 79.5)); sheet4(m, P(1, 32, 3, 78), P(173, 32, 3, 78), P(173, 29, 3, 79.5), P(1, 29, 3, 79.5))
    box(m, 21, 154, 44, 51, 14, 64, { 21, 154, 48, 55 }, { 21, 154, 48, 50 }, { 24, 40, 48, 55 })
    m.mid = { 87, 39 }; run(m, 154, 14, 21, 14, 44, 51, { 24, 150, 48, 55 })
    roof(m, 17, 158, 11, 67, { { 51, 0 }, { 55, 0 }, { 60, 5, 0, 16, 16 } }, function(x, z, y) return math.min(157, math.max(18, x)), y < 53 and 47 or lerp(9, 44, (z - 11) / 56) end)
    box(m, 67, 108, 0, 42, 90, 114, { 67, 108, 81, 124 }, { 70, 105, 81, 83 }, { 68, 77, 104, 123 })
    return m
  end
  -- CINNABAR'S LAB: a barrel roof over a glass gallery, on a yellow storey on stone drums
  B.b_lab = function()
    local m = start('b_lab', 'laboratory'); m.mid = { 48, 48 }
    walls(m, 8, 87, 14, 78, 0, 17, 0, { 8, 87, 80, 95.5 }, { 9, 14, 81, 95, 9 })
    for _, x in ipairs({ 10, 71 }) do lathe(m, x + 7, 80, { { 0, 6.5 }, { 16, 6.5 } }, 10, function(u) return u end, function(y) return 95.5 - y * 0.95 end) end
    box(m, 1, 95, 16, 32, 8, 84, { 1, 95, 64, 79.5 }, { 2, 23, 65, 70 }, { 2, 22, 65, 79.5, 22 })
    m.mid = { 48, 46 }; run(m, 95, 8, 1, 8, 16, 32, { 2, 23, 65, 79.5 })
    local arc = {}
    for i = 0, 10 do local t = i / 10; local x = 5 + 86 * t; arc[i + 1] = { x, 40 + 17 * math.sin(math.pi * (0.06 + 0.88 * t)) - 3 } end
    under(m, arc, 31, 78, function(x, y) return x, math.max(42 + math.abs(x - 48) * 0.16, 64 - (y - 31)) end)
    under(m, arc, 31, 12, function(x, y) return 10 + (x % 8), 57 + (y % 4) end)
    for _, x in ipairs({ 5, 91 }) do run(m, x, 12, x, 78, 31, arc[1][2], { 9, 15, 54, 62 }) end
    vault(m, arc, 10, 83, function(x, y, z) return math.min(90, math.max(6, x)), lerp(10, 36, (z - 10) / 73) + (57 - y) * 0.75 end)
    for _, z in ipairs({ 10, 83 }) do for i = 1, 10 do local p, q = arc[i], arc[i + 1]; local function v(y) return 40.5 + (54 - y) * 0.75 end
      sheet4(m, V(p[1], p[2], z, p[1], v(p[2])), V(q[1], q[2], z, q[1], v(q[2])), V(q[1], q[2] - 4, z, q[1], v(q[2]) + 2.5), V(p[1], p[2] - 4, z, p[1], v(p[2]) + 2.5)) end end
    return m
  end
  -- THE POKEMON LEAGUE: the hall under its barrel roof between two towers carrying the ball, and the round-shouldered gate
  B.b_league = function()
    local m = start('b_league', 'league hall'); m.mid = { 88, 50 }
    local arc = {}
    for i = 0, 10 do local t = i / 10; arc[i + 1] = { 42 + 92 * t, 58 + 9 * math.sin(math.pi * t) } end
    under(m, arc, 0, 94, function(x, y) return math.min(130, math.max(46, x)), y > 58 and 47 or 106 - y end)
    under(m, arc, 0, 18, function(x, y) return 47 + (x % 24), y > 58 and 47 or 60 - y * 0.14 end)
    vault(m, arc, 14, 98, function(x, y, z) return math.min(130, math.max(46, x)), lerp(11, 37, (z - 14) / 84) + (67 - y) * 0.95 end)
    for _, z in ipairs({ 14, 98 }) do for i = 1, 10 do local p, q = arc[i], arc[i + 1]; sheet4(m, V(p[1], p[2], z, p[1], 40 + (67 - p[2]) * 0.8), V(q[1], q[2], z, q[1], 40 + (67 - q[2]) * 0.8), V(q[1], q[2] - 4, z, q[1], 43 + (67 - q[2]) * 0.8), V(p[1], p[2] - 4, z, p[1], 43 + (67 - p[2]) * 0.8)) end end
    -- the hall's long sides, seen from beside it between the towers and behind them
    for _, x in ipairs({ 42, 134 }) do for z = 18, 78, 20 do run(m, x, z, x, math.min(94, z + 20), 0, 58, { 47, 67, 49, 60 }) end end
    for _, x in ipairs({ 11, 131 }) do
      walls(m, x + 5, x + 28, 62, 98, 0, 26, 0, { x + 6, x + 27, 88, 111 }, { x + 6, x + 11, 88, 111, 8 })
      walls(m, x, x + 33, 56, 102, 26, 42, 6, { x, x + 33, 66, 86 }, { x + 6, x + 27, 78, 86 })
      walls(m, x + 3, x + 30, 59, 99, 42, 57, 4, { x + 5, x + 28, 49, 63 }, { x + 8, x + 26, 50, 62 })
      walls(m, x, x + 33, 56, 102, 57, 66, 6, { x, x + 33, 38, 47 }, { x + 6, x + 27, 40, 47 })
      roof(m, x, x + 33, 56, 102, { { 65.9, 0, 6 }, { 68, 0, 6 }, { 68, 1, 6 } }, plan(56, 102, 11, 38, x + 0.5, x + 32.5))
      -- the underside of the two rings that stand out
      m.mid = { x + 16, 79 }
    end
    m.mid = { 88, 98 }
    box(m, 56, 120, 0, 24, 94, 100, { 56, 120, 86, 111 }, { 62, 68, 86, 89 }, { 58, 62, 95, 110 })
    local g = { { 69, 32 }, { 78, 37 }, { 88, 40 }, { 98, 37 }, { 107, 32 } }
    under(m, g, 0, 106, function(x, y) return x, 111.5 - y end); vault(m, g, 92, 106, function(x, y, z) return x, 111.5 - y + 1 end)
    for _, x in ipairs({ 69, 107 }) do run(m, x, 94, x, 106, 0, 32, { 71, 77, 84, 110 }) end
    return m
  end
  -- SAFFRON'S timber house: a hipped plank roof with a beam along its ridge, a gable over the door
  B.b_timber = function()
    local m = start('b_timber', 'timber house')
    walls(m, 3, 109, 24, 82, 0, 31, 0, { 3, 109, 63, 94 }, { 88, 100, 64, 92 })
    roof(m, 1, 111, 18, 87, { { 28, 0 }, { 31, 0 }, { 48, 10, 0, 32, 32 } }, function(x, z, y) return math.min(110, math.max(2, x)), y == 28 and 62.5 or y == 31 and 60 or 32 end)
    box(m, 9, 103, 47, 50, 50, 55, { 12, 100, 26.5, 30 }, { 12, 100, 26.5, 30 }, { 12, 15, 26.5, 30 })
    m.mid = { 56, 72 }
    local g = { { 38, 26 }, { 56, 49 }, { 74, 26 } }
    under(m, { { 41, 28 }, { 56, 46 }, { 71, 28 } }, 0, 88, function(x, y) return x, 95 - y * 1.04 end)
    for _, x in ipairs({ 41, 71 }) do run(m, x, 80, x, 88, 0, 29, { 42, 47, 72, 94 }) end
    vault(m, g, 52, 92, function(x, y, z) return 56 + (x - 56) * 0.55, 46 - (92 - z) * 0.35 + (49 - y) * 0.5 end)
    for i = 1, 2 do local p, q = g[i], g[i + 1]; local function T(x, y, d) return V(x, y - d, 92, 56 + (x - 56) * 0.95, 48 + (49 - y) * 0.62 + d * 0.5) end; both(m, T(p[1], p[2], 0), T(q[1], q[2], 0), T(q[1], q[2], 4)); both(m, T(p[1], p[2], 0), T(q[1], q[2], 4), T(p[1], p[2], 4)) end
    return m
  end
  -- SILPH'S TOWER and the smaller one beside it: storeys of glass with cut corners, a stone rim, a glass barrel along the roof
  local function glass(name, w, top, vault0, cap, base, H, u0, panels)
    return function()
      local m = start(name, 'glass tower'); local rows = #W[name]; local zf = rows * 16 - 14; local x0, x1 = 1, w - 1
      local z0, z1 = zf - 66, zf - 4
      -- the green foot, the storeys (8 rows of the drawing each), the rim
      walls(m, x0, x1, z0, z1, 0, 7, 9, { x0, x1, base - 7, base }, { 10, 38, base - 7, base })
      local y = 7
      while y < H - 0.5 do local h = math.min(16, H - y)
        walls(m, x0 + 1, x1 - 1, z0 + 1, z1 - 1, y, y + h, 9, { x0 + 1, x1 - 1, cap + 22 - h, cap + 22 }, { u0, u0 + 32, cap + 22 - h, cap + 22 }); y = y + 16 end
      roof(m, x0 - 0.5, x1 + 0.5, z0 - 1, z1 + 1, { { H - 1, 0, 10 }, { H + 6, 0, 10 }, { H + 6, 7, 8 }, { H + 4, 8, 7 } }, function(x, z, yy, r)
        local v = lerp(top + 1, cap - 9, (z - z0 + 1) / (z1 - z0 + 2))
        if yy == H - 1 then return 14 + x % 20, cap - 0.5 elseif r[2] == 0 then return 14 + x % 20, cap - 6 end
        return math.min(x1 - 9, math.max(x0 + 9, x)), math.min(cap - 9.5, math.max(top + 9, v)) end)
      -- (the deck under the barrel wears the panels beside it)
      local c, r = w / 2, 27
      m.mid = { c, (z0 + z1) / 2 }
      local arc = {}
      for i = 0, 10 do local t = i / 10; arc[i + 1] = { c - r + 2 * r * t, H + 4 + 19 * math.sin(math.pi * (0.03 + 0.94 * t)) } end
      vault(m, arc, z0 + 7, z1 - 6, function(x, yy, z) return x, lerp(vault0 + 6, vault0 + 34, (z - z0) / (z1 - z0)) + (H + 23 - yy) * 0.55 end)
      for _, z in ipairs({ z0 + 7, z1 - 6 }) do under(m, arc, H + 3, z, function(x, yy) return c + (x - c) * 0.5, panels + (H + 23 - yy) * 0.1 end) end
      -- the porch: its board over the blue door
      box(m, c - 27, c + 27, 0, 16, z1 - 4, zf + 1, { c - 27, c + 27, base - 9, base + 6 }, { c - 20, c + 20, base - 8, base - 6 }, { c - 26, c - 20, base - 8, base + 5 })
      box(m, c - 31, c + 31, 16, 28, z1 - 4, zf + 5, { c - 31, c + 31, base - 25, base - 11 }, { c - 28, c + 28, base - 25, base - 22 }, { c - 30, c - 25, base - 24, base - 12 })
      return m
    end
  end
  B.b_silph = glass('b_silph', 144, 10, 5, 73, 200, 103, 42, 60)
  B.b_silph2 = glass('b_silph2', 112, 9, 5, 73, 120, 55, 16, 60)
  return B
end
return M
