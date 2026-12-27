-- e3ds24: neighbouring maps drawn with the layout a script would give them   -- e3ds24
-- (Emerald 3DS 3410f93 voxel_world.c sLayoutSwaps / NeighbourLayoutId /
-- SwapAsked).
--
-- A few maps swap their layout in their ON_TRANSITION script
-- (setmaplayoutindex), so the header's layout is not what the player sees
-- once there.  The engine runs that script only for the map the player is
-- on (its gen3LayoutOverride + block patch, Builder.layoutOf), so a
-- neighbour seen across a connection was drawn from its header: the Mirage
-- Tower standing over the desert seen from Mauville / Route 112 every day,
-- years after it fell; Mirage Island never seen out in Route 130's sea from
-- Route 129/131.  Upstream asks each swap's condition as the script does,
-- and draws the neighbour from that layout:
--
--   Route 111  -> ROUTE111_NO_MIRAGE_TOWER  when FLAG_MIRAGE_TOWER_VISIBLE is clear
--   Route 130  -> ROUTE130_MIRAGE_ISLAND    when IsMirageIslandPresent
--   Route 131  -> ROUTE131_SKY_PILLAR       always
--
-- Read-only: the flag, the vars and the party are only read (the game's own
-- daily Mirage Island roll is never made from here: a day whose roll has not
-- been made yet answers "not there", as nearly every day does).  The engine's
-- neighbour Map is never changed either: the mod builds the neighbour from a
-- thin view of it whose blocks come from the swapped layout.  Env A/B switch:
-- E3DS_SWAPS24=0.

local V = ...
local Swaps = {}

local FLAG_MIRAGE_TOWER_VISIBLE = 334        -- 0x14E
local VAR_MIRAGE_RND_H = 0x4024

local function game()
  local ok, Game = pcall(require, "src.core.Game")
  return ok and type(Game) == "table" and Game or nil
end

local function flagSet(save, n)
  local flags = save and save.flags
  if type(flags) ~= "table" then return false end
  return flags[("FLAG_G3_%04X"):format(n)] == true
end

-- IsMirageIslandPresent (0x0813793C), without the daily reroll: any party
-- Pokemon whose personality's low 16 bits equal VAR_MIRAGE_RND_H, and only
-- once today's roll has been made (save.gen3MirageDay == today).
function Swaps.mirageIsland(save)
  if type(save) ~= "table" then return false end
  local day0 = tonumber(save.gen3Day0)
  if not day0 then return false end
  local today = math.floor(((os and os.time and os.time()) or 0) / 86400) - day0
  if save.gen3MirageDay ~= today then return false end
  local want = math.floor(tonumber(save.gen3Vars and save.gen3Vars[VAR_MIRAGE_RND_H]) or 0)
  for _, mon in ipairs(save.party or {}) do
    if not mon.species then break end
    local p = tonumber(mon.personality)
    if p and (math.floor(p) % 65536) == want then return true end
  end
  return false
end

-- keyed by the header's layout id (each used by that one map only)
Swaps.LIST = {
  [27]  = { to = 392, name = "ROUTE111_NO_MIRAGE_TOWER",
            swapped = function(save) return not flagSet(save, FLAG_MIRAGE_TOWER_VISIBLE) end },
  [263] = { to = 46, name = "ROUTE130_MIRAGE_ISLAND", swapped = function(save) return Swaps.mirageIsland(save) end },
  [47]  = { to = 319, name = "ROUTE131_SKY_PILLAR" },                -- swapped = nil: always
}

local function blockArray(layout)
  local okM, Map = pcall(require, "src.world.Map")
  if okM and Map and Map.blockArray then return Map.blockArray(layout) end
  return nil
end

-- The layout id a neighbour is drawn with when it differs from its header's
-- (and the bake and the game data both have it), else nil.
function Swaps.layoutFor(map, save, data)
  local def = map and map.def
  local swap = def and Swaps.LIST[def.layoutId]
  if not swap then return nil end
  if swap.swapped and not swap.swapped(save) then return nil end
  local Data = V.require("Data")
  if not (Data.layouts and Data.layouts[swap.to]) then return nil end
  local layout = data and data.map_layouts and data.map_layouts[swap.to]
  if not (layout and layout.width == def.width and layout.height == def.height) then return nil end
  return swap.to, layout
end

-- The map to build a neighbour from: the engine's own, or a view of it
-- drawn from the swapped layout (one view per map and layout, kept on the
-- map so the renderer's built-instance cache keys stay stable).
function Swaps.neighbour(map)
  if os.getenv("E3DS_SWAPS24") == "0" or not map then return map end
  local G = game()
  local id, layout = Swaps.layoutFor(map, G and G.save, G and G.data)
  if not id then return map end
  local held = rawget(map, "_e3ds24View")
  if held and held.layoutId == id then return held.view end
  local blocks = blockArray(layout)
  if not blocks then return map end
  local def = map.def
  local W, H = def.width or 0, def.height or 0
  local view = setmetatable({
    gen3LayoutOverride = id, blockPatch = {}, e3ds24Of = map,
    blockAt = function(_, bx, by)
      if bx < 0 or by < 0 or bx >= W or by >= H then return def.borderBlock end
      return blocks[by * W + bx + 1]
    end,
  }, { __index = map })
  map._e3ds24View = { layoutId = id, view = view }
  return view
end

return Swaps
