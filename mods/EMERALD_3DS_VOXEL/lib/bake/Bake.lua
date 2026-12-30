-- The Lua bake: Emerald 3DS's voxel generators run on the player's ROM,
-- with no Python.  Mirrors mods/EMERALD_3DS_VOXEL/bake/bake.py's
-- `bake_from_checkout` path:
--
--   1. vtree.build_tree(rom, recipe) -> an in-memory Tree (lib/bake/Tree.lua)
--   2. install the generator assets into tree/3ds_port (Bake.install_assets:
--      fetched from the pinned Emerald 3DS commit, cached in the save dir)
--   3. the steps of emerald3ds_builder/voxel.py STEPS (gen_intro_margins is
--      not voxel data and is skipped)
--   4. layouts.lua from data/layouts/layouts.json (Bake.layouts_lua)
--
-- Plain Lua + `bit`; love.* only through what the caller passes in (an
-- inflate function, an HTTP getter, a cache, an output opener), so it can
-- run in a love.thread.  See ARCHITECTURE.md.

local V = ...
local json = V.require("bake/json")

local Bake = {}

-- ── the assets the generators read ───────────────────────────────────────
-- Emerald 3DS's own files (its author's; LICENSE-PORT.md + his personal
-- permission), never shipped with the mod: fetched at bake time from the
-- dev checkout's commit the port follows.
-- e3dsint1: the generators follow Emerald 3DS dev 3410f93 (every ported
-- module checked byte for byte against its Python); Bake.REV picks the
-- Session's rev and the assets' commit together.  "3a1afea" (the old MIT
-- pin) still runs for checks: opts.rev = "3a1afea".
Bake.REVS = {                                                             -- e3dsint1
  ["3a1afea"] = "3a1afea3409e44715d5b3a36dde6d4410b587341",
  ["3410f93"] = "3410f9312fe57c31ab19fa50d80a9c114f85a17e",
}
Bake.REV = "3410f93"                                                      -- e3dsint1
Bake.ASSET_COMMIT = Bake.REVS[Bake.REV]                                   -- e3dsint1 (was 3a1afea)
function Bake.asset_commit(rev)                                           -- e3dsint1
  return Bake.REVS[rev or Bake.REV] or error("Bake: unknown rev " .. tostring(rev), 0)
end
Bake.ASSET_BASE = "https://raw.githubusercontent.com/ZallaxDev/emerald-3ds/"
-- tree-relative paths (the repository's own layout)
Bake.ASSETS = {
  -- the relief fixes the relief and building generators read
  -- (voxel_relief_fixes.py; ~880 KB of JSON)
  "3ds_port/assets/voxel/relief_fixes.json",
  -- VOXEL_ROLE_* numbers gen_voxel_regions.py parses (2 KB)
  "3ds_port/src/voxel/voxel_regions.h",
}
-- The tree pictures the mod draws (not read by the generators).
-- e3ds12: dev 3410f93's 35 (gen_voxel_trees.py SOURCES, lib/TreeArt.lua);
-- b198c08's six are byte-identical there.  A folder whose stamp differs only
-- in this pin gets the pictures alone (BakeJob "trees" state), no re-bake.
Bake.TREE_COMMIT_OLD = "b198c08defb94081ae995796cf75ab8cdb51f2d0"           -- e3ds12
Bake.TREE_COMMIT = "3410f9312fe57c31ab19fa50d80a9c114f85a17e"               -- e3ds12 (was b198c08)
Bake.TREES = { "tree_crown.png", "tree_trunk.png", "tree_small_crown.png", "tree_small_trunk.png",
               "tree_2_small_crown.png", "tree_2_small_trunk.png",
               -- e3ds12: 3410f93's other 29
               "tree_small_trunk_jungle.png", "tree_small_trunk_grass_road.png", "tree_small_trunk_volcan.png",
               "tree_crown_base_floor.png", "tree_crown_base.png", "tree_crown_base_open.png",
               "tree_crown_mossdeep.png", "tree_north_crown.png", "tree_base_mossdeep.png",
               "tree_base_water_mossdeep.png", "tree_north_base_rock.png", "tree_north_base_ash.png",
               "tall_grass.png", "tall_grass_floor.png", "tree_small_trunk_access.png",
               "tree_crown_ash.png", "tree_trunk_ash.png", "tree_trunk_soil.png", "tree_small_crown_ash.png",
               "tree_small_trunk_ash.png", "tree_small_trunk_evergrande.png",
               "tree_crown_mossdeep_large.png", "tree_base_mossdeep_large.png", "tree_base_sand_mossdeep.png",
               "shrub_crown.png", "shrub_crown_open.png", "shrub_floor.png",
               "tree_crown_birth_large.png", "tree_base_birth_large.png" }
Bake.TREE_DIR = "3ds_port/assets/voxel/trees/"

function Bake.asset_url(commit, rel)
  return Bake.ASSET_BASE .. commit .. "/" .. rel
end

-- A fetcher(rel) -> bytes | nil, err for the generator assets, from
--   opts.http(url) -> bytes | nil, err      (the in-game HTTP path)
--   opts.cache_read(key) -> bytes | nil     (e.g. save-dir e3ds_voxel/cache)
--   opts.cache_write(key, bytes)
-- The cache key is "<commit>/<rel>", so a newer pin never reads stale files.
function Bake.fetcher(opts)
  return function(rel, commit)
    commit = commit or Bake.ASSET_COMMIT
    local key = commit .. "/" .. rel
    if opts.cache_read then
      local hit = opts.cache_read(key)
      if hit then return hit end
    end
    if not opts.http then return nil, "no HTTP and not cached: " .. rel end
    local bytes, err = opts.http(Bake.asset_url(commit, rel))
    if not bytes then return nil, err end
    if opts.cache_write then opts.cache_write(key, bytes) end
    return bytes
  end
end

-- Step 2: the assets into the tree.  fetch(rel, commit) -> bytes | nil, err
-- (rev: whose assets, default Bake.REV -- e3dsint1)
function Bake.install_assets(tree, fetch, rev)
  local commit = Bake.asset_commit(rev)                                   -- e3dsint1
  for _, rel in ipairs(Bake.ASSETS) do
    local bytes, err = fetch(rel, commit)                                 -- e3dsint1
    if not bytes then
      error(("Bake: could not fetch %s (%s)"):format(rel, tostring(err)), 0)
    end
    -- CPython's text mode reads CRLF as LF: store the generators' view
    if rel:match("%.json$") or rel:match("%.h$") then bytes = bytes:gsub("\r\n", "\n") end
    tree:write(rel, bytes)
  end
end

-- ── the steps (voxel.py STEPS, in order) ─────────────────────────────────
-- e3dsint1: 3410f93's order (voxel.py STEPS + AFTER): the buildings before
-- the relief, which reads which cells a model owns from buildings.bin
-- (voxel_terraces.modelled).  3a1afea's relief ran first and found none.
Bake.STEPS = {
  { name = "regions", module = "gen_voxel_regions", out = "3ds_port/romfs/voxel/regions.bin", label = "map regions" },
  { name = "signposts", module = "gen_voxel_sign_masks", out = "3ds_port/romfs/voxel/signposts.bin", label = "signposts" },
  { name = "buildings", module = "gen_voxel_buildings", out = "3ds_port/romfs/voxel/buildings.bin", label = "buildings" },
  { name = "relief", module = "gen_voxel_relief", out = "3ds_port/romfs/voxel/relief.bin", label = "terrain relief" },
}
Bake.STEPS_3A1AFEA = { Bake.STEPS[1], Bake.STEPS[2], Bake.STEPS[4], Bake.STEPS[3] }   -- e3dsint1
function Bake.steps_for(rev)                                              -- e3dsint1
  return (rev or Bake.REV) == "3a1afea" and Bake.STEPS_3A1AFEA or Bake.STEPS
end

-- e3dsint1: the part of buildings.bin the relief reads back (header, page
-- table, models, page models, placements, heights: voxel_terraces_b
-- read_buildings), from its first 28 bytes; nil until they are there
function Bake.buildings_head_size(head)
  if #head < 28 or (head:sub(1, 4) ~= "VXB9" and head:sub(1, 4) ~= "VXB8") then return nil end
  local function u16(o) return head:byte(o + 1) + 256 * head:byte(o + 2) end
  local hsize = head:sub(1, 4) == "VXB9" and 28 or 24
  return hsize + 8 * u16(4) + 16 * u16(6) + 8 * u16(8) + 16 * u16(10) + u16(12)
end

-- One generator in a fresh Session (its own "process"): module = the
-- generator's name ("gen_voxel_regions"); progress(fraction, label) optional;
-- output(path) -> writer | nil optional (Session:output); rev (e3dsint1)
-- default Bake.REV
function Bake.run_step(tree, module, progress, output, rev)
  local Session = V.require("bake/Session")
  local S = Session.new(tree, { progress = progress, output = output, rev = rev or Bake.REV })   -- e3dsint1
  S.import(module).main()
  return S
end

-- Between steps: give the finished Session's memory back before the next
-- one starts.  JIT traces hold their constants (the modules' tables, hence
-- every memo cache) until flushed: without the flush hundreds of MB of a
-- finished step stay reachable (JIT on only; a no-op with the JIT off).
function Bake.release()
  if jit and jit.status() then jit.flush() end
  collectgarbage("collect")
  collectgarbage("collect")
end

-- ── step 4: layouts.lua (bake.py write_layouts) ──────────────────────────
local function lua_string(s)
  return '"' .. s:gsub("\\", "\\\\"):gsub('"', '\\"') .. '"'
end

function Bake.layouts_lua(tree)
  local entries = json.decode(tree:must("data/layouts/layouts.json")).layouts
  local lines = { "-- generated by bake/bake.py from the ROM's own layout table; do not edit", "return {" }
  for i, e in ipairs(entries) do
    if e.primary_tileset ~= nil then
      lines[#lines + 1] = ("  [%d] = { id = %s, w = %d, h = %d, primary = %s, secondary = %s },"):format(
        i, lua_string(e.id or ""), e.width or 0, e.height or 0,
        lua_string(e.primary_tileset or ""), lua_string(e.secondary_tileset or ""))
    end
  end
  lines[#lines + 1] = "}"
  return table.concat(lines, "\n") .. "\n"
end

-- ── the options' changes to the input tree (e3ds5) ───────────────────────
-- opts.evergrande: "retail" (default: the tree exactly as the ROM has it,
-- the Ever Grande the launcher plays) or "e3ds" (Emerald 3DS's added
-- content -- lib/bake/added.lua: the enlarged Ever Grande tileset and its
-- palettes 07/12, the Meteor Falls and Abandoned Ship tileset tails --
-- from opts.added_blob, lib/bake/recipes/added.vtree).
-- opts.rev ~= "3a1afea" (the newer generators): Mauville Gym's gate frames.
Bake.EVERGRANDE = { retail = true, e3ds = true }   -- e3ds5

function Bake.apply_options(tree, rom, opts)        -- e3ds5
  local added
  if (opts.evergrande or "retail") == "e3ds" then
    added = V.require("bake/added")
    if not opts.added_blob then error("Bake: EVER GRANDE: EMERALD 3DS needs " .. "lib/bake/recipes/added.vtree", 0) end
    added.apply(tree, added.load(opts.added_blob, opts.inflate))
  elseif not Bake.EVERGRANDE[opts.evergrande or "retail"] then
    error("Bake: unknown evergrande option " .. tostring(opts.evergrande), 0)
  end
  opts.added_blob = nil
  if opts.rev and opts.rev ~= "3a1afea" then
    added = added or V.require("bake/added")
    local at, why = added.electric_gates(rom, tree)
    if not at then error("Bake: Mauville Gym's electric gates: " .. tostring(why), 0) end
  end
end

-- ── the whole bake ───────────────────────────────────────────────────────
-- Bake.run{ rom = bytes, recipe_blob = bytes (lib/bake/recipes/<code>.vtree),
--           inflate = fn, fetch = fn, steps = {names} (default all),
--           progress = fn(fraction, label),
--           open = fn(name) -> writer (optional) }
-- (opts.rom and opts.recipe_blob are cleared: the bake keeps no ROM copy)
-- -> { ["regions.bin"] = bytes, ..., ["layouts.lua"] = text }, tree
--
-- With `open`, the outputs are streamed instead of returned: open(name)
-- ("regions.bin", ..., "layouts.lua") gives an object with :write(chunk)
-- and :close() that raise on failure (BakeThread wraps a love File), each
-- output goes through one in chunks as it is made -- buildings.bin is never
-- one string (gen_voxel_buildings export) -- and the result maps each name
-- to its size in bytes instead.  Every writer is closed before its output's
-- step ends; on an error the ones opened may hold partial files (the caller
-- writes to temporary names and renames once Bake.run returns; BakeThread).
function Bake.run(opts)
  local Tree = V.require("bake/Tree")
  local recipe = V.require("bake/recipe")
  local vtree = V.require("bake/vtree")
  local progress = opts.progress or function() end
  local rom, blob = opts.rom, opts.recipe_blob
  -- memory: the caller's references to the ROM can go (16 MB for the bake)
  opts.rom, opts.recipe_blob = nil, nil
  if #rom < 16 * 1024 * 1024 then
    -- a trimmed dump (rom.py): the cartridge's trailing 0xFF fill cut off
    rom = rom .. string.rep("\255", 16 * 1024 * 1024 - #rom)
  end
  local rcp = recipe.load(blob, opts.inflate)
  local tree = Tree.new()
  progress(0, "Preparing the generators' input tree")
  vtree.build_tree(rom, rcp, tree, function(f) progress(0.1 * f, "Preparing the generators' input tree") end)
  local rev = opts.rev or Bake.REV                                        -- e3dsint1
  opts.rev = rev                                                          -- e3dsint1 (apply_options: gate frames)
  Bake.apply_options(tree, rom, opts)   -- e3ds5
  rom, rcp, blob = nil, nil, nil   -- memory: the tree holds what the steps read
  Bake.install_assets(tree, opts.fetch, rev)                              -- e3dsint1
  local want = {}
  for _, n in ipairs(opts.steps or { "regions", "signposts", "relief", "buildings" }) do want[n] = true end
  local steps = Bake.steps_for(rev)                                       -- e3dsint1
  local out = {}
  -- a writer over opts.open's that counts its bytes (the size returned)
  local function open(name)
    local w = opts.open(name)
    if not w then error("Bake: could not open " .. name .. " for writing", 0) end
    local n, closed = 0, false
    return {
      write = function(_, chunk) n = n + #chunk; w:write(chunk) end,
      close = function()
        if closed then return end
        closed = true
        w:close()
        out[name] = n
      end,
    }
  end
  local function emit(name, bytes)
    if opts.open then
      local w = open(name)
      w:write(bytes)
      w:close()
    else
      out[name] = bytes
    end
  end
  for i, step in ipairs(steps) do                                         -- e3dsint1
    if want[step.name] then                                               -- e3dsint1
      local name = step.out:match("[^/]+$")
      progress(0.1 + 0.9 * (i - 1) / #steps, step.label)
      local output, head
      if opts.open then
        output = function(path)
          if path ~= step.out then return nil end
          local w = open(name)
          -- e3dsint1: a streamed buildings.bin leaves the tree; keep the
          -- head the relief reads back (a few hundred KB, not 45 MB)
          if step.name ~= "buildings" or rev == "3a1afea" then return w end
          local got, need = {}, nil
          local have = 0
          head = function() return table.concat(got) end
          return {
            write = function(_, chunk)
              if need == nil or have < need then
                got[#got + 1] = chunk
                have = have + #chunk
                if need == nil then need = Bake.buildings_head_size(table.concat(got)) end
              end
              w:write(chunk)
            end,
            close = function() w:close() end,
          }
        end
      end
      Bake.run_step(tree, step.module, function(f, label)
        progress(0.1 + 0.9 * (i - 1 + f) / #steps, label)
      end, output, rev)                                                   -- e3dsint1
      -- a generator that streamed its file left it out of the tree
      local bytes = tree:read(step.out)
      if bytes then
        emit(name, bytes)
      elseif out[name] == nil then
        error("Bake: the generators did not make " .. step.out, 0)
      elseif head then                                                    -- e3dsint1
        local h = head()
        local need = Bake.buildings_head_size(h)
        if not need or #h < need then error("Bake: buildings.bin too short for the relief", 0) end
        tree:write(step.out, h:sub(1, need))
      end
      bytes = nil
      -- e3dsint1: 3410f93's fifth file, made beside buildings.bin
      if step.name == "buildings" and rev ~= "3a1afea" then
        local lights = tree:read("3ds_port/romfs/voxel/windowlights.bin")
        if not lights then error("Bake: the generators did not make windowlights.bin", 0) end
        emit("windowlights.bin", lights)
      end
      Bake.release()
    end
  end
  emit("layouts.lua", Bake.layouts_lua(tree))
  progress(1, "done")
  return out, tree
end

return Bake
