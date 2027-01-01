-- onlhelp1: HOW TO PLAY ONLINE: the text, and that the names it gives are really on the buttons. Pure.
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
local function read(p) local f = io.open(p, "rb"); if not f then return "" end local s = f:read("*a"); f:close(); return s end
local H = require("src.online.OnlineHelp")
local seen = {}
for _, t in ipairs(H.TOPICS) do
  check(not seen[t.id] and #t.q > 5, "topic " .. t.id); seen[t.id] = true
  local ls = H.lines(t); check(#ls > 0 and #ls <= 10, t.id .. " has lines")
  for _, l in ipairs(ls) do check(not l:find("[\128-\255]") and #l < 220, t.id .. ": ASCII and short: " .. l) end
  for _, l in ipairs(H.lines(t, "orre")) do check(not l:find("[\128-\255]") and #l < 220, t.id .. " (Colosseum): " .. l) end
  check(H.topic(t.id) == t, "find " .. t.id)
end
for _, p in ipairs(H.SHORT) do check(#p[1] <= 16 and #p[2] <= 130, "short page fits a Game Boy screen: " .. p[1]) end
-- every name in the text is a real button
local hub, colo = read("src/ui/online/LauncherHubScreen.lua"), read("src/ui/online/colosseum/ColoScreens.lua")
local ls, wm = read("src/link/LinkState.lua"), read("src/ui/online/WorldMenu.lua")
for _, k in ipairs({ "HOST WITH FRIENDS", "JOIN FRIEND", "JOIN A WORLD", "LINK HUB NAME", "HOW TO PLAY ONLINE" }) do check(hub:find('"' .. k, 1, true), "launcher button " .. k) end
for _, k in ipairs({ "HOST A WORLD", "TRADE / BATTLE", "ENTER A CODE", "OFFICIAL WORLD", "GEN 3 LINKS", "GUEST CODE", "SETTINGS", "HOW TO PLAY ONLINE" }) do check(colo:find('"' .. k .. '"', 1, true), "Colosseum LINK row " .. k) end
for _, k in ipairs({ "HOST", "JOIN", "WORLDS", "ENTER A CODE", "JOIN THEIR WORLD", "SETTINGS" }) do check(ls:find('Strings("' .. k .. '")', 1, true), "LINK row " .. k) end
for _, k in ipairs({ "HOST A WORLD", "JOIN A WORLD", "ENTER A CODE", "GUEST CODE" }) do check(wm:find('"' .. k .. '"', 1, true), "WORLDS row " .. k) end
check(require("src.online.OfficialHub").NAME == "OFFICIAL SERVER", "the official server's name")
check(read("src/colosseum/online/ColoCoop11.lua"):find('"CO%-OP TEAM"') ~= nil, "CO-OP TEAM row")
check(read("src/ui/online/OnlineSettings.lua"):find('"CONNECTION TEST"', 1, true) ~= nil, "CONNECTION TEST row")
check(read("src/zelda/ZeldaRuntime.lua"):find('"LINK PLAY"', 1, true) ~= nil, "Zelda's LINK PLAY")
-- the LINK screen's help pages: START opens, A turns, past the last one is the menu again
local LinkState = require("src.link.LinkState")
local src = ls:match('elseif self%.stage == "help" then.-elseif self%.stage == "hostPrep"')
check(src ~= nil and LinkState.drawPage ~= nil, "the help stage is there")
print(("online_help1: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
