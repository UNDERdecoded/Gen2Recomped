-- -- tr2: WHERE A TRANSLATED LINE COMES FROM, in one order.
--
-- Every layer is a catalog in the translator's shape ({ [source] = final }).
-- They are laid lowest first, so a later layer wins a line both have:
--
--   machine  translations/<version>-<source>-<target>.json   (worker.lua)
--   pack     community override packs                        (Packs.lua, -- tr3)
--   official translations/official/<version>-<target>.json   (Official.lua)
--
-- Each provider is fn(version, source, target) -> catalog or nil, so a new
-- layer is one entry here and nothing in Service changes.

local Layers = {}

Layers.ORDER = { "machine", "pack", "official" }

Layers.providers = {
  -- the machine catalog is read by Service (it already had the reader) and
  -- handed to build() rather than read twice
  machine = nil,
  -- -- tr3: community packs, compiled on the main thread (src/translation/Packs.lua);
  -- this only reads translations/packs/compiled/<version>-<target>.json
  pack = function(version, _, target)
    local ok, catalog = pcall(function()
      return (require("src.translation.Packs").read(version, target))
    end)
    return ok and catalog or nil
  end,
  official = function(version, _, target)
    local ok, catalog = pcall(function()
      return (require("src.translation.Official").read(version, target))
    end)
    return ok and catalog or nil
  end,
}

-- The catalog the game installs.  `machine` is the already-read machine
-- catalog.  -> merged catalog, { [layer] = lines it supplied }
function Layers.build(version, source, target, machine)
  local out, counts = {}, {}
  for _, name in ipairs(Layers.ORDER) do
    local layer
    if name == "machine" then layer = machine
    else
      local fn = Layers.providers[name]
      layer = fn and fn(version, source, target) or nil
    end
    local n = 0
    for s, r in pairs(type(layer) == "table" and layer or {}) do
      if type(s) == "string" and type(r) == "string" then out[s] = r; n = n + 1 end
    end
    counts[name] = n
  end
  return out, counts
end

-- Lines the machine should not translate because a higher layer has them.
function Layers.covered(version, source, target)
  local covered = {}
  for _, name in ipairs(Layers.ORDER) do
    if name ~= "machine" then
      local fn = Layers.providers[name]
      for s in pairs((fn and fn(version, source, target)) or {}) do covered[s] = true end
    end
  end
  return covered
end

return Layers
