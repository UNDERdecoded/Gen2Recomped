-- optreset1: RESET TO DEFAULT(S) in the options of every game. Pure (a small love stub, files in memory).
package.path = "./?.lua;./?/init.lua;" .. package.path
local n, bad = 0, 0
local function check(c, w) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. w) end end
local files, clock = {}, 100
love = love or {}
love.timer = { getTime = function() return clock end }
love.system = love.system or { getOS = function() return "Windows" end }
love.filesystem = { getInfo = function(p) return files[p] and { type = "file", size = #files[p] } end, read = function(p) return files[p] end,
  write = function(p, s) files[p] = s; return true end, createDirectory = function() return true end, remove = function(p) files[p] = nil; return true end }
local OR, SD, GO = require("src.core.OptionReset"), require("src.core.SaveData"), require("src.core.GenOptions")
-- asked twice, and the question runs out
local st = {}
check(not OR.confirm(st) and OR.state(st) == "ask", "first press asks"); check(OR.confirm(st) and OR.state(st) == "done", "second press does it")
check(not OR.confirm(st), "asks again"); clock = clock + 60; check(OR.state(st) == nil and not OR.confirm(st), "the question runs out")
-- the cartridge games' table
local o = SD.defaultOptions()
local keep = { mods = { a = true }, modOptions = { a = { x = 1 } }, bindings = { z = "a" }, online = { displayName = "ME", port = 9 }, saveSlots = { 1 }, achievements = false, dataDir = "D:/x", launcherTheme = "t" }
for k, v in pairs(keep) do o[k] = v end
for _, k in ipairs(OR.KEYS) do o[k] = "changed" end
for _, k in ipairs(OR.CLEAR) do o[k] = 2 end
o.touchControls = { enabled = false, layouts = { portrait = { a = 1 } } }
o.battleUi, o.menuStyle = { crystal = "emerald", red = "gold" }, { platinum = "black" }
OR.options(o, "crystal")
local d = SD.defaultOptions()
for _, k in ipairs(OR.KEYS) do check(d[k] ~= nil and o[k] == d[k], "back to default: " .. k) end
for _, k in ipairs(OR.CLEAR) do check(o[k] == nil, "not set again: " .. k) end
for k, v in pairs(keep) do check(o[k] == v, "left alone: " .. k) end
check(o.touchControls.enabled and o.touchControls.layouts.portrait.a == 1, "touch pad on, its layout kept")
check(o.battleUi.crystal == nil and o.battleUi.red == "gold" and o.menuStyle.platinum == "black", "only this game's BATTLE UI")
-- "not set" reaches the file too
local stored = { shinyOdds = 4096, stereo = false, mods = { a = true }, perGeneration = { [2] = { shinyOdds = 8, colors = "dmg" } } }
GO.fold(stored, SD.mergeOptions(OR.options({ textSpeed = 1 }, "crystal")), 2)
check(stored.shinyOdds == nil and stored.stereo == nil and GO.override(stored, "shinyOdds", 2) == nil, "cleared on disk")
check(GO.override(stored, "colors", 2) == d.colors, "an own value of this generation is the default now")
local part = { shinyOdds = 4096 }; GO.fold(part, { musicVol = 3 }, 2); check(part.shinyOdds == 4096, "a partial write clears nothing")
-- the row
local wrote, applied = 0, 0
local g = { save = { options = { musicVol = 1, textSpeed = 1, tilt = 2 }, party = { "x" } }, applyOptions = function() applied = applied + 1 end, writeOptions = function() wrote = wrote + 1 end }
local row = OR.row()
row.activate(g); check(g.save.options.musicVol == 1 and row.value(g) ~= "", "one press changes nothing")
row.activate(g); check(g.save.options.musicVol == 7 and g.save.options.tilt == 0 and wrote == 1 and applied == 1 and g.save.party[1] == "x", "two presses reset, apply and save")
check(#OR.LABEL <= 17, "fits a Game Boy row")
-- Colosseum / Heart of Orre / XD
local OS, GS = require("src.colosseum.ColoOptionsSettings"), require("src.colosseum.GfxSettings")
OS.apply = function() end
local doc, gd = OS.load(), GS.load()
OS.set(doc, "musicVol", 0); OS.set(doc, "textSpeed", 120); OS.set(doc, "gameSpeed", 4); GS.set(gd, "preset", "low")
OR.disc()
check(OS.load() == doc and doc.musicVol == 1 and doc.textSpeed == 60 and doc.gameSpeed == 1, "disc settings back")
check(GS.load() == gd and gd.preset == GS.defaultPreset("Windows"), "graphics preset back")
check(files[OS.PATH]:find("musicVol = 1") and files[GS.PATH] ~= nil, "both files written")
local function has(rows, f) local l = rows[#rows]; return l and (l.action == "resetAll" or l.id == "resetAll") end
local XO = require("src.xd.Xd22Options")
for _, p in ipairs({ "sound", "text", "controls", "graphics", "online" }) do check(has(XO.pageRows(p)), "XD page " .. p) end
local GX = require("src.ui.colosseum.GfxOptions")
for i, p in ipairs(GX.PAGES) do local s = setmetatable({ page = i }, { __index = GX }); s:rebuild(); check(has(s.rows), "Colosseum page " .. p.id) end
-- Zelda
local saved
local host = { version = "alttp", options = { musicVol = 0, sfxVol = 2, bindings = { 1 } }, zopts = { scale = "fit", game = { alttp = { zoom = 2, widescreen = false, other = 5 }, minishcap = { widescreen = false } } }, game = { zoomLv = 2 } }
OR.zelda(host, function(t) saved = t end)
check(saved == host.options and saved.musicVol == 7 and saved.sfxVol == 7 and saved.bindings[1] == 1 and host.zopts.scale == "integer", "Zelda settings back")
check(host.zopts.game.alttp.zoom == nil and host.zopts.game.alttp.widescreen == nil and host.zopts.game.alttp.other == 5 and host.zopts.game.minishcap.widescreen == false and host.game.zoomLv == nil, "only this game's")
local f = io.open("src/ui/OptionsMenu.lua", "rb"):read("*a"); check(f:find("OptionReset\").row(Strings)", 1, true), "every generation's list has the row")
print(("optreset1: %d checks, %d failed"):format(n, bad)); if bad > 0 then os.exit(1) end
