-- cpflow1 (CPLUS-STORYFLOW-1, 2026-12-28): THE STORY-FLOW AUDIT. "check for more bugs like this" (the Phenac arrival that
-- froze): for every DISC room the + layer touches - overlays (npcs / triggers / props / doors / zones), road ends (the
-- road's seamless hand-off: no field fade-in) - it walks the room script's MAIN loop and every function's native-58
-- walk-in boxes (the disc's auto-start event zones) and reports where the + layer could block, skip or double them:
--   ROAD      the room is a road end (arrivals skip the fade-in: needs field/Black67.stale, cpflow1)
--   BOX-PROP  a solid + prop stands in / within 6 u of a walk-in box (Wes could not reach the zone)
--   BOX-NPC   a + npc in / within 6 u of a box (a body blocking, or a sight battle firing on the same step)
--   BOX-TRIG  a + trigger overlapping a box (two scenes on one step: the + script and the disc's)
--   WALKIN    a + walk-in trigger (fires on entry) - its gate is printed: it must not be open at a story arrival
--   BOX-DOOR  a + door circle overlapping a box (Wes leaves before the disc scene)
-- Room scripts are read at run time from a Colosseum cache (disc data: never in the repo):
--   CPFLOW_CACHE=<save dir>/colosseum python tools/run_lua_check.py tools/colosseum_plus/cpflow1_story_audit.lua
-- Output: CPFLOW_OUT (default: print). Pure helpers in M (the test drives them without a cache).
package.path = "./?.lua;./?/init.lua;" .. package.path

local M = {}
M.NEAR = 6

-- the boxes of a script: { fn, x1, z1, x2, z2, main } (native 58 with the player 0/100 and four constants)
function M.boxes(SC, s)
  local h = SC.parse(s)
  if not h then return {}, nil end
  local out, mainFn = {}, nil
  for fn = 0, h.count - 1 do
    local calls = SC.calls(s, h, fn)
    local has31 = false
    for _, c in ipairs(calls) do
      if c.native == 31 then has31 = true end
      local a = c.args
      if c.native == 58 and type(a[3]) == "number" and type(a[4]) == "number" and type(a[5]) == "number" and type(a[6]) == "number" then
        out[#out + 1] = { fn = fn, x1 = math.min(a[3], a[5]), z1 = math.min(a[4], a[6]), x2 = math.max(a[3], a[5]), z2 = math.max(a[4], a[6]) }
      end
    end
    if has31 and not mainFn then mainFn = fn end
  end
  for _, b in ipairs(out) do b.main = b.fn == mainFn end
  return out, mainFn
end

-- distance from a point to a box (0 inside)
function M.boxDist(b, x, z)
  local dx = math.max(b.x1 - x, 0, x - b.x2)
  local dz = math.max(b.z1 - z, 0, z - b.z2)
  return math.sqrt(dx * dx + dz * dz)
end

-- a centred rectangle (trigger w / d) against a box
function M.rectHits(b, x, z, w, d)
  w, d = (w or 0) / 2, (d or 0) / 2
  return x + w >= b.x1 and x - w <= b.x2 and z + d >= b.z1 and z - d <= b.z2
end

local function whenText(w)
  if w == nil then return "always" end
  if type(w) ~= "table" then return tostring(w) end
  local parts = {}
  for k, v in pairs(w) do
    if type(v) == "table" then parts[#parts + 1] = k .. "{" .. whenText(v) .. "}" else parts[#parts + 1] = k .. "=" .. tostring(v) end
  end
  table.sort(parts)
  return table.concat(parts, " ")
end
M.whenText = whenText

-- the findings for one room: overlays = list of overlay tables, boxes from M.boxes, road = list of road-end labels
function M.findings(room, overlays, boxes, road)
  local out = {}
  local function add(kind, what) out[#out + 1] = { room = room, kind = kind, what = what } end
  for _, r in ipairs(road or {}) do add("ROAD", r) end
  for _, ov in ipairs(overlays) do
    for _, b in ipairs(boxes) do
      local bx = ("fn%d box %.0f..%.0f / %.0f..%.0f%s"):format(b.fn, b.x1, b.x2, b.z1, b.z2, b.main and " (main loop)" or "")
      for _, p in ipairs(ov.props or {}) do
        if p.solid ~= false and type(p.x) == "number" and M.boxDist(b, p.x, p.z) <= M.NEAR then add("BOX-PROP", ("%s prop %s at %.0f,%.0f near %s"):format(ov._file or "?", tostring(p.id), p.x, p.z, bx)) end
      end
      for _, n in ipairs(ov.npcs or {}) do
        if type(n.x) == "number" and M.boxDist(b, n.x, n.z) <= M.NEAR + (n.sight or 0) then add("BOX-NPC", ("%s npc %s at %.0f,%.0f%s near %s"):format(ov._file or "?", tostring(n.id), n.x, n.z, n.sight and (" sight " .. n.sight) or "", bx)) end
      end
      for _, t in ipairs(ov.triggers or {}) do
        if type(t.x) == "number" and M.rectHits(b, t.x, t.z, t.w, t.d) and (t.w or 0) < 1000 then add("BOX-TRIG", ("%s trigger %s (%s) over %s"):format(ov._file or "?", tostring(t.id), tostring(t.script), bx)) end
      end
      for _, d in ipairs(ov.doors or {}) do
        if type(d.x) == "number" and M.boxDist(b, d.x, d.z) <= (d.r or 5) then add("BOX-DOOR", ("%s door %s at %.0f,%.0f near %s"):format(ov._file or "?", tostring(d.id), d.x, d.z, bx)) end
      end
    end
    for _, t in ipairs(ov.triggers or {}) do
      if t.walkIn then add("WALKIN", ("%s trigger %s (%s) when %s"):format(ov._file or "?", tostring(t.id), tostring(t.script), whenText(t.when))) end
    end
  end
  return out
end

-- ---- the run (needs CPFLOW_CACHE) --------------------------------------------------------------------------------------
local function main()
  local cache = os.getenv("CPFLOW_CACHE")
  if not cache then print("cpflow1_story_audit: set CPFLOW_CACHE=<save dir>/colosseum (the run reads the room scripts there)"); return end
  local SC = require("src.colosseum.ScriptCode")
  local dir = "src/colosseum/plus/data/overlays/"
  local rooms, order = {}, {}
  local function roomOf(name) if not rooms[name] then rooms[name] = { ov = {}, road = {} }; order[#order + 1] = name end; return rooms[name] end
  -- overlays (the manifest lists them; a directory listing would need a shell: read the manifest)
  local man = dofile("src/colosseum/plus/data/manifest.lua")
  local files = {}
  local function collect(t) for _, v in pairs(t) do if type(v) == "string" and v:match("^overlays/") then files[#files + 1] = v elseif type(v) == "table" then collect(v) end end end
  collect(man)
  -- CPFLOW_LIST = a file of overlay paths (one "overlays/<name>.lua" a line) for overlays the manifest does not name
  -- (quest packs load their own); the manifest's are kept, duplicates skipped
  if os.getenv("CPFLOW_LIST") then
    local seen = {}
    for _, v in ipairs(files) do seen[(v:gsub("%.lua$", ""))] = true end
    for l in io.lines(os.getenv("CPFLOW_LIST")) do
      l = l:gsub("%s+$", ""):gsub("\\", "/")
      if l:match("^overlays/") and not seen[(l:gsub("%.lua$", ""))] then seen[(l:gsub("%.lua$", ""))] = true; files[#files + 1] = l end
    end
  end
  for _, rel in ipairs(files) do
    local p = "src/colosseum/plus/data/" .. rel .. (rel:match("%.lua$") and "" or ".lua")
    local ok, ov = pcall(dofile, p)
    if ok and type(ov) == "table" and ov.room then ov._file = rel; table.insert(roomOf(ov.room).ov, ov) end
  end
  -- road ends
  for _, rel in ipairs((function() local l = {}; local function c(t) for _, v in pairs(t) do if type(v) == "string" and v:match("^rooms/") then l[#l + 1] = v elseif type(v) == "table" then c(v) end end end; c(man); return l end)()) do
    local p = "src/colosseum/plus/data/" .. rel .. (rel:match("%.lua$") and "" or ".lua")
    local ok, def = pcall(dofile, p)
    if ok and type(def) == "table" and type(def.segment) == "table" then
      for _, en in ipairs({ "a", "b" }) do
        local e = def.segment[en]
        if type(e) == "table" and type(e.place) == "string" then table.insert(roomOf(e.place).road, (def.id or rel) .. " end " .. en .. " entry " .. tostring(e.entry or 1)) end
      end
    end
  end
  table.sort(order)
  local lines = { "room\tkind\twhat" }
  local counts = {}
  for _, name in ipairs(order) do
    local r = rooms[name]
    local fh = io.open(cache .. "/data/generated/colosseum_scripts/" .. name .. ".scd", "rb")
    local boxes, mainFn = {}, nil
    if fh then local s = fh:read("*a"); fh:close(); boxes, mainFn = M.boxes(SC, s) end
    lines[#lines + 1] = ("%s\tROOM\tmain fn %s, %d walk-in boxes, %d overlays, %d road ends%s"):format(name, tostring(mainFn), #boxes, #r.ov, #r.road, fh and "" or " (no script in the cache)")
    for _, fnd in ipairs(M.findings(name, r.ov, boxes, r.road)) do
      lines[#lines + 1] = fnd.room .. "\t" .. fnd.kind .. "\t" .. fnd.what
      counts[fnd.kind] = (counts[fnd.kind] or 0) + 1
    end
  end
  local sum = {}
  for k, v in pairs(counts) do sum[#sum + 1] = k .. " " .. v end
  table.sort(sum)
  lines[#lines + 1] = "SUMMARY\t" .. #order .. " rooms\t" .. table.concat(sum, ", ")
  local outp = os.getenv("CPFLOW_OUT")
  if outp then local o = assert(io.open(outp, "w")); o:write(table.concat(lines, "\n"), "\n"); o:close(); print("cpflow1_story_audit: " .. #lines .. " lines -> " .. outp)
  else print(table.concat(lines, "\n")) end
end

if not CPFLOW_AUDIT_LIB then main() end
return M
