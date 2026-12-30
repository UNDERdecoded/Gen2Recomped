-- ACHIEVEMENTS: writes the files RecompLauncher takes, one per game (ach1).
--
--   python tools/run_lua_check.py tools/achievements/export.lua
--
-- Out: dist/achievements/<release id>--<game>.json (ACH_OUT = another folder,
-- which must exist). Refuses to write a list with a mistake in it. The user
-- uploads the files on RecompLauncher's site; nothing here uses the network.
package.path = "./?.lua;./?/init.lua;" .. package.path
local Lists = require("src.achievements.Lists")
local Json = require("src.link.Json")

local out = os.getenv("ACH_OUT")
if not out or out == "" then
  out = "dist/achievements"
  local sep = package.config:sub(1, 1)
  local dir = out:gsub("/", sep)
  os.execute(sep == "\\" and ('if not exist "%s" mkdir "%s"'):format(dir, dir) or ('mkdir -p "%s"'):format(dir))
end

local ORDER = { "id", "title", "description", "points", "type", "event", "bonus", "icon" }
local function text(def)
  local L = { "{", '  "format": 1,', '  "game": ' .. Json.encode(def.game) .. ",", '  "source": "events",', '  "achievements": [' }
  for i, a in ipairs(def.achievements) do
    local f = {}
    for _, k in ipairs(ORDER) do
      if a[k] ~= nil then f[#f + 1] = ('"%s": %s'):format(k, Json.encode(a[k])) end
    end
    L[#L + 1] = "    { " .. table.concat(f, ", ") .. " }" .. (i < #def.achievements and "," or "")
  end
  L[#L + 1] = "  ],"; L[#L + 1] = '  "leaderboards": []'; L[#L + 1] = "}"
  return table.concat(L, "\n") .. "\n"
end

local failed = 0
for _, game in ipairs(Lists.ORDER) do
  local bad = Lists.check(game)
  if #bad > 0 then
    failed = failed + 1
    print(table.concat(bad, "\n"))
  else
    local def = Lists.export(game)
    local path = out .. "/" .. def.game .. ".json"
    local s = text(def)
    assert(type(Json.decode(s)) == "table", "the file written is not JSON")
    local f = assert(io.open(path, "wb"))
    f:write(s); f:close()
    local pts = 0
    for _, a in ipairs(def.achievements) do pts = pts + a.points end
    print(("%s  %d achievements, %d points"):format(path, #def.achievements, pts))
  end
end
if failed > 0 then error(failed .. " list(s) with mistakes: nothing written for them") end
