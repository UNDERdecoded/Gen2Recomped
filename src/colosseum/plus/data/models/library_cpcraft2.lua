-- COLOSSEUM+ asset library (CPLUS-CRAFT-2, 2026-12-27, "-- cpcraft2"): THE HUNTER CRAFT, detail pass 3 - extra ORIGINAL
-- parts at each craft's cpintro12 origin, drawn by intro/CpiCraft.lua (M.XPARTS; not room catalog pieces). Made headless
-- in Blender by tools/colosseum_plus/assets/make_library_models_cpcraft2.py (seeded; no disc data). Per craft:
-- _x = permanent detail, _brk = breakable bits (hidden downed), _xg = their lights, _dmg = the damage overlay (hit /
-- downed), _emb = its burning edges + embers; lib_craft_drone_lod2 (+ _glow) = the far swarm drone.
local L = { kind = "models", list = {} }
local function add(id, title) L.list[#L.list + 1] = { id = id, file = "models/" .. id .. ".glb", title = "LIB-CPCRAFT2: " .. title } end
local NAMES = { bike = "HOVER-BIKE", gunship = "HARPOON GUNSHIP", boat = "JET BOAT", sub = "PURSUIT SUB", drone = "HUNTER DRONE" }
local WHAT = { x = "detail (trims, panel insets, nozzles, cables, sensors, gun / gear detail)", brk = "breakable antennae / masts / domes",
  xg = "antenna strobes + sensor lenses (emissive)", dmg = "battle damage (soot, torn plates, ribs, flaps, cables, stumps)",
  emb = "burning edges + embers (emissive)" }
-- the files per kind and slot (a part over 60 KB is written as name, name_b, name_c ... at the same origin); only parts
-- whose files are written are listed. CpiCraft.XPARTS reads this table.
L.parts = {
  bike = { x = { "", "b", "c" }, brk = { "" }, xg = { "" }, dmg = { "" }, emb = { "" } },
  gunship = { x = { "", "b", "c", "d" }, brk = { "" }, xg = { "" }, dmg = { "" }, emb = { "", "b" } },
  boat = { x = { "", "b" }, brk = { "" }, xg = { "" }, dmg = { "" }, emb = { "" } },
  sub = { x = { "", "b" }, brk = { "" }, xg = { "" }, dmg = { "" }, emb = { "" } },
  drone = { x = { "", "b" }, brk = { "" }, xg = { "" }, dmg = { "" }, emb = { "" } },
}
for _, k in ipairs({ "bike", "gunship", "boat", "sub", "drone" }) do
  local P = L.parts[k]
  if P then
    for _, slot in ipairs({ "x", "brk", "xg", "dmg", "emb" }) do
      local sufs = P[slot]
      if sufs then
        local ids = {}
        for i, s in ipairs(sufs) do
          local id = "lib_craft_" .. k .. "_" .. slot .. (s ~= "" and ("_" .. s) or "") .. "_cpc2"
          ids[i] = id
          add(id, "the " .. NAMES[k] .. "'s " .. WHAT[slot] .. (s ~= "" and (" - part " .. i) or ""))
        end
        P[slot] = ids
      end
    end
  end
end
L.swarm = { lod2 = "lib_craft_drone_lod2_cpc2", lod2glow = "lib_craft_drone_lod2_glow_cpc2" }
add(L.swarm.lod2, "the far swarm HUNTER DRONE (LOD 2: lofted pod, duct rims, skids)")
add(L.swarm.lod2glow, "the far swarm drone's duct discs + eye (emissive)")
return L
