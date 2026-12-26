-- THE POKé FINDER'S LIST: every wild Pokémon of one map by the way it is met, with its share, its levels and whether it is
-- caught.  Read from the same encounter tables the wild battles use, so it can never disagree with them.
local M = {}

-- { key, name on the tab }
M.WAYS = { { "grass", "GRASS" }, { "water", "SURF" }, { "OLD_ROD", "OLD ROD" }, { "GOOD_ROD", "GOOD ROD" }, { "SUPER_ROD", "SUPER ROD" }, { "rock", "SMASH" } }

--- One table's slots, added up per species and sorted by share.
function M.gather(slots, buckets, first, span)
  local by, list, before, sum = {}, {}, 0, 0
  for i, upto in ipairs(buckets or {}) do
    local s = slots[(first or 1) + i - 1]
    if s and type(s.species) == "string" then   -- (an empty slot holds 0)
      local row = by[s.species]
      if not row then row = { species = s.species, share = 0, min = s.min, max = s.max }; by[s.species] = row; list[#list + 1] = row end
      row.share = row.share + (upto - before) * 100 / (span or 100)
      sum = sum + (upto - before) * 100 / (span or 100)
      row.min, row.max = math.min(row.min, s.min), math.max(row.max, s.max)
    end
    before = upto
  end
  for _, r in ipairs(list) do r.share = r.share * 100 / sum end
  table.sort(list, function(a, b) if a.share ~= b.share then return a.share > b.share end return a.species < b.species end)
  return list
end

--- { { key, name, rows = { { species, name, share, min, max, seen, caught } } } }, caught species, species in all.
function M.pages(data, save, mapDef, mapId)
  local def = require("src.world.Encounter").forMap(data, mapDef, mapId, nil, save) or {}
  local dex, pages, caught, all, known = save.pokedex or {}, {}, 0, 0, {}
  for _, way in ipairs(M.WAYS) do
    local t, rows = def[way[1]], nil
    if t and t.slots and (t.rate or 0) > 0 then rows = M.gather(t.slots, t.buckets, 1, t.bucketSpan) end
    local rod = def.fish and def.fish.rods and def.fish.rods[way[1]]
    if rod then rows = M.gather(def.fish.slots, rod.buckets, rod.first, def.fish.rodSpan) end
    if rows and #rows > 0 then
      for _, r in ipairs(rows) do
        r.name = (data.pokemon[r.species] or {}).name or r.species
        r.caught = dex.owned and dex.owned[r.species] and true or false
        r.seen = r.caught or (dex.seen and dex.seen[r.species] and true) or false
        if not known[r.species] then known[r.species] = true; all = all + 1; if r.caught then caught = caught + 1 end end
      end
      pages[#pages + 1] = { key = way[1], name = way[2], rows = rows }
    end
  end
  return pages, caught, all
end

return M
