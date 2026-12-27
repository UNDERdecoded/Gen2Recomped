-- e3ds3: port of 3ds_port/scripts/reliefbin.py (Emerald 3DS dev 3410f93):
-- read relief.bin. Python reads a path; here every reader takes the bytes
-- (callers pass tree:must(path)).
--
--   load(b) -> layouts, cuts
--     layouts[lid] = {base, w, h, level, grids}; grids[M.ck(x, y)] = 1-based
--       rows of 1-based values (Python's grids[(x, y)][j][i] is [j+1][i+1])
--     cuts[py.key(lay, x, y)] = {variant, foot, ground, wall, sides, flags,
--       drawing}; drawing = the variant's 18 values (1-based) or nil
--   tail_start(b) -> at, end          (0-based offsets)
--   tail_tables(b) -> py.dict tag -> {at, raw}, in file order
--   load_upright_blob(b) -> set {[py.key(lay, x, y)] = true}
--   load_steps_blob(b) -> py.dict py.key(lay, x, y) -> riser mask (file order)

local V, S, M = ...
M = M or {}
local py = V.require("bake/py")
local bit = require("bit")
local band = bit.band

function M.ck(x, y) return y * 256 + x end

function M.load(b)
  assert(b:sub(1, 4) == "VXL4")
  local hd = py.unpack_from("<HH", b, 4)
  local n, side = hd[1], hd[2]
  local G = side * side
  local out = {}
  for k = 0, n - 1 do
    local e = py.unpack_from("<HHHHIh", b, 8 + 14 * k)
    local lid, cells, w, h, off, base = e[1], e[2], e[3], e[4], e[5], e[6]
    local unit = band(h, 0x4000) ~= 0 and 2 or 1
    local wide = band(w, 0x4000) ~= 0
    if wide then unit = 1 end
    local grids = {}
    for c = 0, cells - 1 do
      local o = off + c * (2 + G * (wide and 2 or 1))
      local x, y = b:byte(o + 1), b:byte(o + 2)
      local vals = py.unpack_from("<" .. G .. (wide and "h" or "b"), b, o + 2)
      local rows = {}
      for j = 0, side - 1 do
        local row = {}
        for i = 0, side - 1 do row[i + 1] = vals[j * side + i + 1] * unit end
        rows[j + 1] = row
      end
      grids[M.ck(x, y)] = rows
    end
    out[lid] = { base = base, w = band(w, 0x03FF), h = band(h, 0x03FF), level = band(w, 0x8000) ~= 0, grids = grids }
  end
  local at = py.unpack_from("<I", b, #b - 8)[1]
  local t = py.unpack_from("<HH", b, at)
  local nv, nc = t[1], t[2]
  local variants = {}
  for k = 0, nv - 1 do variants[k] = py.unpack_from("<HH16H", b, at + 4 + 36 * k) end
  local cuts = {}
  local o = at + 4 + 36 * nv
  for c = 0, nc - 1 do
    local r = py.unpack_from("<HBBHhHHBB", b, o + 14 * c)
    local var = r[4]
    cuts[py.key(r[1], r[2], r[3])] = {
      variant = var, foot = r[5], ground = r[6], wall = r[7], sides = r[8], flags = r[9],
      drawing = var < nv and variants[var] or nil,
    }
  end
  return out, cuts
end

function M.tail_start(b)
  assert(b:sub(-4) == "CUTS")
  local at = py.unpack_from("<I", b, #b - 8)[1]
  local t = py.unpack_from("<HH", b, at)
  return at + 4 + 36 * t[1] + 14 * t[2], #b - 8
end

local SIZES = { EDGE = 18, UNDR = 58, OPEN = 2, UPRT = 4, STEP = 6 }

function M.tail_tables(b)
  local at, e = M.tail_start(b)
  local out = py.dict()
  while at + 8 <= e and SIZES[b:sub(at + 1, at + 4)] do
    local tag = b:sub(at + 1, at + 4)
    local n = py.unpack_from("<H", b, at + 4)[1]
    local size = 8 + SIZES[tag] * n
    out:set(tag, { at, b:sub(at + 1, at + size) })
    at = at + size
  end
  return out
end

function M.load_upright_blob(b)
  local t = M.tail_tables(b):get("UPRT")
  local out = {}
  if t == nil then return out end
  local raw = t[2]
  local n = py.unpack_from("<H", raw, 4)[1]
  for k = 0, n - 1 do
    local r = py.unpack_from("<HBB", raw, 8 + 4 * k)
    out[py.key(r[1], r[2], r[3])] = true
  end
  return out
end

function M.load_steps_blob(b)
  local t = M.tail_tables(b):get("STEP")
  local out = py.dict()
  if t == nil then return out end
  local raw = t[2]
  local n = py.unpack_from("<H", raw, 4)[1]
  for k = 0, n - 1 do
    local r = py.unpack_from("<HBBH", raw, 8 + 6 * k)
    out:set(py.key(r[1], r[2], r[3]), r[4])
  end
  return out
end

return M
