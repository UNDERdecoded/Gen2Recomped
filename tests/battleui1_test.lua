-- BATTLE UI = COLOSSEUM / XD over another game's battle (battleui1, 2026-12-31): the battle is one picture of the
-- window's own shape, painted under the UI surface, and the surface stays the host game's for what it lays over it.
package.path = "./?.lua;./?/init.lua;" .. package.path
pcall(require, "tests.love_stub")
local n, bad = 0, 0
local function ok(c, what) n = n + 1; if not c then bad = bad + 1; print("FAIL " .. what) end end

local S3 = require("src.battle.BattleStyle3D")
local function size(w, h, phone) local a, b = S3.pictureSize(w, h, phone); return a .. "x" .. b end
ok(size(1280, 720) == "1280x720", "16:9 is the window itself")
ok(size(1024, 768) == "1024x768", "4:3 is the window itself")
ok(size(2560, 1080) == "2560x1080", "21:9 keeps its width")
ok(size(3840, 2160) == "1920x1080", "4K is drawn at 1080 lines, same shape")
ok(size(2400, 1080, true) == "1600x720", "a phone on its side: 720 lines, same shape")
ok(size(1080, 2400, true) == "720x1600", "an upright phone: its short side counts")
local vp = {}; for i = 1, 16 do vp[i] = i end
local t = S3.tallView(vp, 2 / 3)
ok(t[1] == 1 and t[4] == 4 and t[9] == 9 and t[16] == 16, "an upright window keeps the picture's width")
ok(t[5] == 2.5 and t[8] == 4 and vp[5] == 5, "and sees more above and below")

-- what stands over the battle
local battle = {}
battle.game = { stack = { states = { {}, battle } } }
ok(S3.covered(battle) == false, "nothing over it")
battle.game.stack.states[3] = { draw = function() end }
ok(S3.covered(battle) == false, "a YES/NO box leaves the HP boxes")
battle.game.stack.states[3] = { wantsFillScale = function() return true end }
ok(S3.covered(battle) == true, "a whole screen hides them")
ok(S3.hostFourth(battle) == "RUN", "the fourth command is the host's")

-- the hooks on BattleState
local BS = require("src.battle.BattleStyle")
local B = { uiSize = function() return 1, 2 end, draw = function() return "own" end, holdsUISurface = function() return "own" end,
  bgMode = function() return "world" end, sgbPalettes = function() return "own" end, isWideBattleLayout = function() return false end,
  gen3Layout = function() return true end, gen4Layout = function() return false end, colorMode = function() return "own" end,
  enter = function() end, update = function() end, wantsFillScale = function() return "own" end }
B.__index = B
BS.install(B)
local own = setmetatable({}, B)
ok(own:paintsWindow() == false and own:draw() == "own" and own:bgMode() == "world" and own:holdsUISurface() == "own"
  and own:sgbPalettes() == "own" and select(2, own:uiSize()) == 2, "OWN battles are untouched")
local function styled(host, fam) return setmetatable({ battleStyle = { ctx = { family = fam or "gc", donor = "colosseum" }, hostVersion = host } }, B) end
for host, want in pairs({ adventure_red = "240x160", emerald = "240x160", crystal = "160x144", platinum = "256x192", black = "256x192" }) do
  local b = styled(host)
  local w, h = b:uiSize()
  ok(w .. "x" .. h == want, host .. " keeps its own surface, got " .. w .. "x" .. h)
  local z = b:sgbPalettes()
  ok(b:paintsWindow() and b:draw() == nil and b:holdsUISurface() == false and b:bgMode() == "black", host .. " paints the window")
  ok(z[1].colors == false and z[1].w == w and z[1].h == h, host .. " true colour in every COLORS mode")
  ok(b:wantsFillScale() == "own", host .. " boxes keep the host's size")
end

-- each game's own HUD tiles
local HT = require("src.render.HudTiles")
local host = HT.captureState()
HT.restoreState({ font = { hud = { hpBarTiles = 9 } } })
ok(HT.geometry().hpBarTiles == 9, "the donor's own HUD geometry while its screen is drawn")
HT.restoreState(host)
ok(HT.geometry().hpBarTiles ~= 9, "and the host's again after it")

-- who paints, by the stack
local Game = require("src.core.Game")
local s = styled("adventure_red")
ok(Game.windowSceneInStack({ states = { own, s, {} } }, 1) == s, "the styled battle under a box paints")
ok(Game.windowSceneInStack({ states = { own, s, {} } }, 3) == nil, "not when an opaque screen covers it")
ok(Game.windowSceneInStack({ states = { own, {} } }, 1) == nil, "an OWN battle never does")
print(("battleui1_test: %d checks, %d failed"):format(n, bad))
if bad > 0 then os.exit(1) end
