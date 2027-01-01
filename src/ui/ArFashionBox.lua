-- ADVENTURE RED'S FASHION BOX (key item 356).  The patched ROM gives it an item field-use function that closes the
-- bag and runs a script: a scrolling list of Red's outfits, then, for the one picked, a fade and a fanfare and the
-- avatar's graphics variables (VAR_0x4054.. the walking, running, ... sheets, VAR_0x4062 and VAR_0x408A the outfit
-- number).  Two outfits are open to Red in this build -- the Original clothes and the FireRed / LeafGreen clothes
-- ("he just shifts his cap the other way round", the walkthrough says); the rest of the list is for later chapters.
--
-- The variables below are the ones the ROM's own outfit scripts write (S1470809 and S14707C8, `callnative 805BE61` /
-- `80568A9` then redraw the avatar from them); the port draws the avatar from VAR_0x408A (AdventureRedStoryPhase).
local Font = require("src.render.Font")
local Theme = require("src.ui.Theme")

local ArFashionBox = {}
ArFashionBox.__index = ArFashionBox

-- The eight rows of the ROM's list (the strings after the Eevee-lution names at ROM 0x14700AF: Original, FireRed & LeafGreen,
-- Date, Special, XXXXXXXXX, Rocket, Traditional, Alola), each with the variables its outfit script writes for Red
-- (VAR_0x408B = 0): the walking sheet ids 0x4054.., 0x4060, 0x4062 (the outfit) and 0x408A (its number).  `unlock` is the
-- variable the later outfits wait on: S141AC35 and its five siblings send the player to "I don't have that costume yet."
-- unless it holds 0xFF.  The first two are always open.
ArFashionBox.OUTFITS = {
  { name = "Original", vars = { [0x4054] = 0, [0x4055] = 1, [0x4056] = 2, [0x4057] = 3, [0x4058] = 4, [0x4059] = 6,
                                 [0x4060] = 135, [0x4062] = 0, [0x408A] = 0 } },
  { name = "FireRed & LeafGreen", vars = { [0x4054] = 7, [0x4055] = 8, [0x4056] = 9, [0x4057] = 10, [0x4058] = 11,
                                            [0x4059] = 13, [0x4060] = 148, [0x4062] = 1, [0x408A] = 1 } },
  { name = "Date", unlock = 0x4080, vars = { [0x4054] = 256, [0x4056] = 257, [0x4057] = 258, [0x4058] = 259,
                                              [0x4060] = 151, [0x4062] = 3, [0x408A] = 2 } },
  { name = "Special", unlock = 0x4081, vars = { [0x4054] = 260, [0x4056] = 261, [0x4057] = 262, [0x4058] = 263,
                                                 [0x4060] = 154, [0x4062] = 4, [0x408A] = 3 } },
  { name = "XXXXXXXXX", unlock = 0x4082, vars = { [0x4054] = 264, [0x4056] = 265, [0x4057] = 266, [0x4058] = 267,
                                                   [0x4060] = 153, [0x4062] = 5, [0x408A] = 4 } },
  { name = "Rocket", unlock = 0x4083, vars = { [0x4054] = 268, [0x4056] = 269, [0x4057] = 270, [0x4058] = 271,
                                                [0x4060] = 149, [0x4062] = 2, [0x408A] = 5 } },
  { name = "Traditional", unlock = 0x4084, vars = { [0x4054] = 272, [0x4056] = 273, [0x4057] = 274, [0x4058] = 275,
                                                     [0x4060] = 150, [0x4062] = 6, [0x408A] = 6 } },
  { name = "Alola", unlock = 0x4085, vars = { [0x4054] = 276, [0x4056] = 277, [0x4057] = 278, [0x4058] = 279,
                                               [0x4060] = 152, [0x4062] = 7, [0x408A] = 7 } },
}
ArFashionBox.LOCKED_TEXT = require("src.core.Strings").source("{PLAYER}: I don't have that costume\nyet.")
ArFashionBox.VISIBLE = 4   -- the original shows four rows at a time

--- Whether the player may put this outfit on.
function ArFashionBox.unlocked(save, index)
  local outfit = ArFashionBox.OUTFITS[index]
  if not outfit then return false end
  if not outfit.unlock then return true end
  local v = save and save.gen3Vars and tonumber(save.gen3Vars[outfit.unlock]) or 0
  return v >= 0xFF
end

--- The outfit Red wears now: the ROM's outfit number, 0 until the box has been used.
function ArFashionBox.current(save)
  local v = save and save.gen3Vars and tonumber(save.gen3Vars[0x408A]) or 0
  return math.max(1, math.min(#ArFashionBox.OUTFITS, v + 1))
end

--- Put an outfit on: write the ROM's variables, then redraw the walker.
function ArFashionBox.wear(game, index)
  local outfit = ArFashionBox.OUTFITS[index]
  if not outfit then return false end
  local save = game.save
  save.gen3Vars = save.gen3Vars or {}
  for var, value in pairs(outfit.vars) do save.gen3Vars[var] = value end
  local Phase = require("src.world.AdventureRedStoryPhase")
  Phase.applyPlayerRole(game.data, save)
  local player = game.overworld and game.overworld.player
  if player and player.refreshForm then player:refreshForm(game.data) end
  return true
end

--- `opts.reopen` brings the Start menu back (the bag that opened the box handed it over: see Gen3BagMenu:act).
function ArFashionBox.new(game, opts)
  local self = setmetatable({}, ArFashionBox)
  self.game = game
  self.reopen = opts and opts.reopen
  self.index = 1   -- the cartridge's list always opens on its first row
  self.top = 1
  return self
end

-- WHAT THE CARTRIDGE DOES AFTER A CHOICE, MEASURED IN BIZHAWK:
--   * B: the list closes and the field is back; the Start menu does NOT return.
--   * an open outfit (S14707C8 / S1470809): `fadescreen 1` (about 18 frames to black), `playfanfare 0x10C`, `waitfanfare`
--     (black for about 285 frames in all: the fanfare is 250), the variables, the avatar redrawn, `fadescreen 0` -- and the
--     START MENU is on screen again (cursor on BAG) as the picture comes back.
--   * a locked outfit: the box "{Red}: I don't have that costume yet." (typed out, A to close), then a fade to black and
--     back (about 18 + 20 frames), and the field; no Start menu.
-- Both are run as script rows so the fade, the fanfare and the lock are the engine's own.
function ArFashionBox.rows(index, unlocked)
  if unlocked then
    return {
      { "g3_lock", true },
      { "g3_fade_screen", 1 },
      { "g3_play_fanfare", "SONG_10C", 0x10C },
      { "g3_wait_fanfare" },
      { "g3_fashion_apply", index },
      { "g3_fade_screen", 0 },
      { "g3_release" },
    }
  end
  return {
    { "g3_lock", true },
    { "show_text", require("src.core.Strings")(ArFashionBox.LOCKED_TEXT) },
    { "g3_fade_screen", 1 },
    { "g3_fade_screen", 0 },
    { "g3_release" },
  }
end

-- the GBA screen, as the Start menu declares it: the list is drawn from the screen's own top-left corner
function ArFashionBox:uiSize()
  return 240, 160
end

function ArFashionBox:update()
  local input = self.game.input
  local n = #ArFashionBox.OUTFITS
  local Sound = require("src.core.Sound")
  -- MEASURED IN BIZHAWK: the list does not wrap (UP on the first row and DOWN on the last stay put), and it
  -- scrolls so that a row stays visible beyond the cursor: going down the cursor stops on the third line and the list moves
  -- under it until the last four rows show; going up it stops on the second line until the first four show.
  if input:wasPressed("up") then
    if self.index > 1 then
      self.index = self.index - 1
      if self.index - self.top + 1 < 2 and self.top > 1 then self.top = self.index - 1 end
    end
  elseif input:wasPressed("down") then
    if self.index < n then
      self.index = self.index + 1
      if self.index - self.top + 1 > 3 and self.top + ArFashionBox.VISIBLE - 1 < n then self.top = self.index - 2 end
    end
  elseif input:wasPressed("a") then
    Sound.play(self.game.data, "Press_AB")
    local game, index = self.game, self.index
    game.stack:pop()
    local ow = game.overworld
    if ow and ow.runner and not ow.runner:isRunning() then
      ow.runner:run(ArFashionBox.rows(index, ArFashionBox.unlocked(game.save, index)),
                    { mapId = ow.map and ow.map.id, fashionReopen = self.reopen })
    elseif ArFashionBox.unlocked(game.save, index) then
      ArFashionBox.wear(game, index)   -- no field to run the script on (a test stand)
    end
    return
  elseif input:wasPressed("b") then
    Sound.play(self.game.data, "Press_AB")
    self.game.stack:pop()
    return
  end
  local v = ArFashionBox.VISIBLE
  if self.index < self.top then self.top = self.index end
  if self.index > self.top + v - 1 then self.top = self.index - v + 1 end
end

-- MEASURED OFF THE ORIGINAL ROM RUNNING IN BIZHAWK: the list is a window at the screen's top left (tile 0,0, 17 x 9
-- tiles), four rows at a 14 px pitch with the first row's text at x = 16 and the cursor at x = 8, and a brown triangle
-- on the frame's top / bottom edge, at the window's middle, while there are rows above / below.
local ROW_PITCH = 14
local ROW0_Y = 8

local function arrow(cx, cy, up)
  love.graphics.setColor(0.55, 0.25, 0.1, 1)
  if up then
    love.graphics.polygon("fill", cx - 6, cy + 3, cx + 6, cy + 3, cx, cy - 3)
  else
    love.graphics.polygon("fill", cx - 6, cy - 3, cx + 6, cy - 3, cx, cy + 3)
  end
  love.graphics.setColor(0, 0, 0, 1)
end

function ArFashionBox:draw()
  local n, v = #ArFashionBox.OUTFITS, ArFashionBox.VISIBLE
  local tx, ty, tw, th = 0, 0, 17, 9
  Font.drawBox(tx, ty, tw, th)
  love.graphics.setColor(0, 0, 0, 1)
  for row = 1, v do
    local outfit = ArFashionBox.OUTFITS[self.top + row - 1]
    if outfit then Font.draw(outfit.name, 16, ROW0_Y + (row - 1) * ROW_PITCH) end
  end
  Font.drawCode(Theme.cursor, 8, ROW0_Y + (self.index - self.top) * ROW_PITCH)
  if self.top > 1 then arrow(tw * 4, 3, true) end
  if self.top + v - 1 < n then arrow(tw * 4, th * 8 - 4, false) end
  love.graphics.setColor(1, 1, 1, 1)
end

return ArFashionBox
