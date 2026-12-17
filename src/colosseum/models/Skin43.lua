-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE ENVELOPE MODEL MATRIX PER FRAME (models round 2, cacheVersion 43). No love.* in
-- the import half.
--
-- Skin39 bakes 0x80197A64's matrix M(owner) into the skinned vertices from the REST pose
-- of the path x .. owner (x = the nearest SKELETON / SKELETON_ROOT at or above the owner).
-- The game recomputes it every frame (0x801AAEA8 runs per draw), so where a clip animates
-- a joint of that path the bake is only right at rest: 110 .pkx / characters, up to a
-- model's size off (scratch models2/lua/skin2.lua: COMBUSKEN, KADABRA, DEOXYS, MEWTWO,
-- GROVYLE ...). The port now keeps the bake and corrects it per frame:
--   vertex = world_j * invBind_j * M(t) * M(rest)^-1 * baked
-- with M(t) by the same rule (x has 0x2 or no inverse bind: inverse(x.world) *
-- owner.world, else inverse(x.world * x.invBind) * owner.world; x == owner: constant).
-- The palette gets one slot per (joint, animated owner) (CmdlFormat.build, HsdScene
-- inf.owner: "-- models" lines); <id>.cenv lists the owners and which slots each owns;
-- Skeleton._palette is wrapped to multiply those slots by M(t) * M(rest)^-1.
--
-- .cenv, little-endian: "CENV" u32 version 1, u32 owner count, per owner u16 owner joint,
-- u16 x joint, u16 kind (2 = inverse(x.world) * owner.world, 3 = with x's inverse bind),
-- u16 0; u32 slot count, per slot u16 palette slot (1-based), u16 owner joint.

local M = {}
M.MAGIC, M.VERSION = "CENV", 1
M.OFF = false
M.MAX_PALETTE = 96 -- CmdlSkin.BUCKETS' largest: past it the GPU path is gone, so the owner slots are dropped at import
M.stats = { models = 0, slots = 0 }

local floor = math.floor
local function has(v, b) return floor(v / b) % 2 == 1 end

-- ---- import -----------------------------------------------------------------------------------
-- The owner JObjs whose holder path a clip animates: { [JObj] = true } or nil.
function M.animatedOwners(dat)
  local A = require("src.colosseum.HsdAnim")
  local sd = dat:root("scene_data")
  local list = sd and dat:ptr(sd)
  local parent, owners, animated = {}, {}, {}
  local guard = 0
  local function walk(j, p)
    while j and guard < 16384 do
      guard = guard + 1
      if parent[j] ~= nil then return end
      parent[j] = p or false
      local f = dat:u32(j + 4)
      local d = (not has(f, 0x4000) and not has(f, 0x20)) and dat:ptr(j + 0x10) or nil
      local dg = 0
      while d and dg < 256 do
        dg = dg + 1
        local pobj, pg = dat:ptr(d + 0x0C), 0
        while pobj and pg < 1024 do
          pg = pg + 1
          local pf = dat:u16(pobj + 0x0C) % 0x4000
          if pf >= 0x2000 and pf < 0x3000 then owners[j] = true end
          pobj = dat:ptr(pobj + 4)
        end
        d = dat:ptr(d + 4)
      end
      local c = dat:ptr(j + 8)
      if c and not has(f, 0x1000) then walk(c, j) end
      j = dat:ptr(j + 0x0C)
    end
  end
  local want = {} -- the joints of some owner's holder path (only those are worth decoding)
  -- AnimJoint trees walk like the JObj trees
  local function marks(j, a)
    local g = 0
    while j and a and g < 16384 do
      g = g + 1
      local ao = dat:ptr(a + 8)
      local fo = ao and dat:ptr(ao + 8)
      local fg = 0
      while fo and fg < 64 and want[j] and not animated[j] do
        fg = fg + 1
        local data, len = dat:ptr(fo + 0x10), dat:u32(fo + 4)
        if data and len > 0 and 0x20 + data + len <= #dat.raw then
          local ok, keys = pcall(A.decodeKeys, dat.raw, 0x20 + data, len, dat:u8(fo + 0x0D), dat:u8(fo + 0x0E))
          -- moved = a value other than the joint's rest value (a clip may hold a joint still
          -- somewhere else than its rest: the bake is then off for that whole clip)
          local ty = dat:u8(fo + 0x0C)
          local restOff = (ty >= 1 and ty <= 3) and 0x14 + (ty - 1) * 4 or (ty >= 5 and ty <= 7) and 0x2C + (ty - 5) * 4 or (ty >= 8 and ty <= 10) and 0x20 + (ty - 8) * 4 or nil
          if ok and #keys > 0 then
            local rv = restOff and dat:f32(j + restOff) or nil
            for _, k in ipairs(keys) do
              if math.abs(k[2] - keys[1][2]) > 1e-5 or (rv and math.abs(k[2] - rv) > 1e-4) then animated[j] = true; break end
            end
          end
        end
        fo = dat:ptr(fo)
      end
      local ac = dat:ptr(a)
      if ac then marks(not has(dat:u32(j + 4), 0x1000) and dat:ptr(j + 8) or nil, ac) end
      a = dat:ptr(a + 4)
      j = dat:ptr(j + 0x0C)
    end
  end
  local roots = {}
  for si = 0, 255 do
    local set = list and dat:ptr(list + si * 4)
    if not set then break end
    roots[#roots + 1] = set
    walk(dat:ptr(set), nil)
  end
  local paths = {}
  for o in pairs(owners) do
    if not has(dat:u32(o + 4), 0x2) then
      local x, path, g = o, {}, 0
      while x and g < 256 do
        g = g + 1
        path[#path + 1] = x
        if dat:u32(x + 4) % 4 ~= 0 then break end
        x = parent[x] or nil
      end
      if x and x ~= o then
        paths[o] = path
        for _, q in ipairs(path) do want[q] = true end
      end
    end
  end
  if not next(paths) then return nil end
  for _, set in ipairs(roots) do
    local root, aj = dat:ptr(set), dat:ptr(set + 4)
    for k = 0, 255 do
      local a = aj and dat:ptr(aj + k * 4)
      if not a then break end
      marks(root, a)
    end
  end
  local out, n = {}, 0
  for o, path in pairs(paths) do
    for _, q in ipairs(path) do if animated[q] then out[o] = true; n = n + 1; break end end
  end
  return n > 0 and out or nil
end

-- the owner rows for the .cenv: { {owner ix, x ix, kind} }
function M.ownerRows(dat, skel, palOwner)
  local jofIx = {}
  for j, ix in pairs(skel.index) do jofIx[ix] = j end
  local rows, seen = {}, {}
  for _, oix in pairs(palOwner) do
    if not seen[oix] then
      seen[oix] = true
      local o = jofIx[oix]
      local x, g = o, 0
      while x and g < 256 do
        g = g + 1
        if dat:u32(x + 4) % 4 ~= 0 then break end
        local p = skel.joints[skel.index[x]].parent
        x = p and p > 0 and jofIx[p] or nil
      end
      if x and x ~= o then
        local kind = (has(dat:u32(x + 4), 0x2) or not dat:ptr(x + 0x38)) and 2 or 3
        rows[#rows + 1] = { oix, skel.index[x], kind }
      end
    end
  end
  table.sort(rows, function(a, b) return a[1] < b[1] end)
  return rows
end

local function u16le(v) return string.char(v % 256, floor(v / 256) % 256) end
local function u16at(s, o) local a, b = s:byte(o + 1, o + 2); return a + b * 256 end
function M.build(rows, palOwner)
  local Cmdl = require("src.colosseum.CmdlFormat")
  local out = { M.MAGIC, Cmdl.u32le(M.VERSION), Cmdl.u32le(#rows) }
  for _, r in ipairs(rows) do out[#out + 1] = u16le(r[1]) .. u16le(r[2]) .. u16le(r[3]) .. u16le(0) end
  local slots = {}
  for s, o in pairs(palOwner) do slots[#slots + 1] = { s, o } end
  table.sort(slots, function(a, b) return a[1] < b[1] end)
  out[#out + 1] = Cmdl.u32le(#slots)
  for _, s in ipairs(slots) do out[#out + 1] = u16le(s[1]) .. u16le(s[2]) end
  return table.concat(out)
end

function M.parse(bytes)
  local Cmdl = require("src.colosseum.CmdlFormat")
  if type(bytes) ~= "string" or #bytes < 16 or bytes:sub(1, 4) ~= M.MAGIC then return nil end
  if Cmdl.u32at(bytes, 4) ~= M.VERSION then return nil end
  local n = Cmdl.u32at(bytes, 8)
  local o = 12
  local owners = {}
  for i = 1, n do
    if o + 8 > #bytes then return nil end
    owners[i] = { owner = u16at(bytes, o), x = u16at(bytes, o + 2), kind = u16at(bytes, o + 4), slots = {} }
    o = o + 8
  end
  if o + 4 > #bytes then return nil end
  local ns = Cmdl.u32at(bytes, o)
  o = o + 4
  local byOwner = {}
  for _, w in ipairs(owners) do byOwner[w.owner] = w end
  for _ = 1, ns do
    if o + 4 > #bytes then return nil end
    local w = byOwner[u16at(bytes, o + 2)]
    if w then w.slots[#w.slots + 1] = u16at(bytes, o) end
    o = o + 4
  end
  return { owners = owners }
end

-- ColosseumImport:_model's hook: <id>.cenv when the palette has owner slots
function M.write(imp, dat, res, info, id, rec)
  if not (info and info.palOwner and res and res.skel) then return false end
  local rows = M.ownerRows(dat, res.skel, info.palOwner)
  if #rows == 0 then return false end
  local Import = require("src.colosseum.ColosseumImport")
  rec.env = Import.ANIM_DIR .. id .. ".cenv"
  imp:_write(rec.env, M.build(rows, info.palOwner))
  imp.stats.envOwnerModels = (imp.stats.envOwnerModels or 0) + 1
  return true
end

-- ---- run time ---------------------------------------------------------------------------------
local Sk
local function skel() Sk = Sk or require("src.colosseum.Skeleton"); return Sk end

local function Mof(sk, w, world)
  local S = skel()
  local out = {}
  if w.kind == 2 then
    S.mul34(out, S.inverse34(world[w.x]), world[w.owner])
  else
    local t = {}
    S.mul34(t, world[w.x], sk.invRest[w.x])
    S.mul34(out, S.inverse34(t), world[w.owner])
  end
  return out
end

-- sk: Skeleton; doc: M.parse result. The skeleton must be at rest (CmdlSkin.new leaves it so).
function M.attachDoc(sk, doc)
  if not (sk and doc and #doc.owners > 0) then return false end
  for _, w in ipairs(doc.owners) do
    if not (sk.world[w.owner] and sk.world[w.x]) then return false end
    w.restInv = skel().inverse34(Mof(sk, w, sk.restWorld))
  end
  sk._env = doc
  M.stats.models = M.stats.models + 1
  M.install()
  return true
end

function M.attach(cm, cache, file)
  local sk = cm and cm.skin and cm.skin.skeleton
  if not sk or sk._env ~= nil then return false end
  local path = type(file) == "string" and file:gsub("/m/([^/]+)%.cmdl$", "/a/%1.cenv") or nil
  local bytes = path and path ~= file and cache and cache.read and cache:read(path)
  if type(bytes) ~= "string" then return false end
  local ok = M.attachDoc(sk, M.parse(bytes))
  if ok and cm.skin.pose then cm.skin:pose(cm.skin.lastClip, cm.skin.lastFrame or 0) end
  return ok
end

local c, tmp = {}, {}
function M.apply(sk)
  local doc = sk._env
  if not doc or M.OFF then return end
  local S = skel()
  local pal = sk.pal
  for _, w in ipairs(doc.owners) do
    S.mul34(c, Mof(sk, w, sk.world), w.restInv)
    for _, slot in ipairs(w.slots) do
      local o = (slot - 1) * 12
      for q = 1, 12 do tmp[q] = pal[o + q] end
      local r = {}
      S.mul34(r, tmp, c)
      for q = 1, 12 do pal[o + q] = r[q] end
      M.stats.slots = M.stats.slots + 1
    end
  end
end

function M.install()
  if M.installed then return end
  M.installed = true
  local S = skel()
  local o = S._palette
  S._palette = function(self, ...)
    local r = o(self, ...)
    if self._env then M.apply(self) end
    return r
  end
end

return M
