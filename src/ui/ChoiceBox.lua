-- YES/NO choice box (InitYesNoTextBoxParameters: above the text box, right).

local Font = require("src.render.Font")
local Theme = require("src.ui.Theme")
local Strings = require("src.core.Strings")
local Timing = require("src.core.Timing")

local ChoiceBox = {}
ChoiceBox.__index = ChoiceBox

function ChoiceBox.new(game, onChoose, opts)
  local self = setmetatable({}, ChoiceBox)
  self.game = game
  self.onChoose = onChoose
  -- some of the original's prompts start on NO (e.g. release)
  self.index = (opts and opts.defaultNo) and 2 or 1
  -- BIT_NO_MENU_BUTTON_SOUND: PC-session prompts stay silent
  self.noSound = (opts and opts.noSound) or false
  -- Only a choice box sitting on top of an ANCHORED dialogue box rides the
  -- anchor with it (TextBox passes it).  A bare one -- the battle's switch
  -- offer, a shop or PC confirm -- belongs over the screen that pushed it,
  -- and docking it to the window edge instead tears it off that screen by
  -- however far the letterbox sits from the edge.
  self.anchor = opts and opts.anchor or nil
  local box = Theme.choiceBox
  -- r147: a Gen 2 cartridge's own YES/NO spot (src/ui/Gen2YesNo147.lua)
  do
    local okY, Y = pcall(require, "src.ui.Gen2YesNo147")
    local okP, b = false, nil
    if okY then okP, b = pcall(Y.place, game, opts) end
    if okP and type(b) == "table" then box = b end
  end
  self.tx = (opts and opts.tx) or box.tx
  self.ty = (opts and opts.ty) or box.ty
  self.tw = (opts and opts.tw) or box.tw
  self.th = (opts and opts.th) or box.th
  if require("src.core.GameVersion").isAdventureRed() then self.uiSize = ChoiceBox.arUiSize end
  return self
end

-- THE SURFACE THIS BOX IS LAID OUT FOR.  A state that does not say is a Game Boy screen and Game:draw
-- centres it in a wider surface -- forty pixels to the right on a Hoenn cartridge -- which pushed
-- the YES/NO box (tile 20, laid out for the 240-wide field) off the right edge: "ES / YD / NC".
-- It sits over the dialogue box, so it asks for the dialogue box's own surface (TextBox:uiSize).
function ChoiceBox:arUiSize()
  return require("src.ui.Theme").uiSize()
end

function ChoiceBox:update(dt)
  local input = self.game.input
  -- Both branches of DisplayTwoOptionMenu hold 15 frames with the menu still
  -- on screen before TwoOptionMenu_RestoreScreenTiles hands control back
  -- (engine/menus/text_box.asm:322-323, :333-334).
  if self.pending ~= nil then
    self.holdFrames = self.holdFrames - 1
    if self.holdFrames <= 0 then
      local yes = self.pending
      self.pending = nil
      self.game.stack:pop()
      self.onChoose(yes)
    end
    return
  end
  if input:wasPressed("up") or input:wasPressed("down") then
    self.index = self.index == 1 and 2 or 1
  elseif input:wasPressed("a") then
    -- HandleMenuInput_ (home/window.asm): SFX_PRESS_AB on A and B alike
    if not self.noSound then
      require("src.core.Sound").play(self.game.data, "Press_AB")
    end
    self.pending = (self.index == 1)
    self.holdFrames = Timing.YES_NO_ANSWER
  elseif input:wasPressed("b") then
    if not self.noSound then
      require("src.core.Sound").play(self.game.data, "Press_AB")
    end
    -- .choseSecondMenuItem writes wCurrentMenuItem = 1 before the hold, so
    -- the cursor visibly snaps to NO for those 15 frames
    self.index = 2
    self.pending = false
    self.holdFrames = Timing.YES_NO_ANSWER
  end
end

function ChoiceBox:draw()
  local tx, ty, tw, th = self.tx, self.ty, self.tw, self.th
  -- rides the same bottom anchor as the dialogue box it sits above, so the
  -- pair travels together (the anchor keeps each element's gap from the edge)
  local r = self.anchor and self.game and self.game.renderer
  if r and r.setUIAnchor then
    r:setUIAnchor(tx * 8, ty * 8, tw * 8, th * 8, self.anchor)
  end
  Font.drawBox(tx, ty, tw, th)
  love.graphics.setColor(0, 0, 0, 1)
  -- r145: a Gen 2 cartridge's own labels ("Yes" / "No" on Prism and
  -- Polished) -- field.gen2RomTables.yesNo145 (src/import/Gen2Parity145.lua)
  local yesLabel, noLabel = Strings("YES"), Strings("NO")
  do
    local okV, GV = pcall(require, "src.core.GameVersion")
    local f = okV and GV.isGen2 and GV.isGen2() and self.game and self.game.data and self.game.data.field
    local yn = f and f.gen2RomTables and f.gen2RomTables.yesNo145
    if type(yn) == "table" and type(yn.yes) == "string" and type(yn.no) == "string" then yesLabel, noLabel = yn.yes, yn.no end
  end
  Font.draw(yesLabel, (tx + 2) * 8, (ty + 1) * 8)
  Font.draw(noLabel, (tx + 2) * 8, (ty + 3) * 8)
  Font.drawCode(Theme.cursor, (tx + 1) * 8,
                (ty + (self.index == 1 and 1 or 3)) * 8)
  love.graphics.setColor(1, 1, 1, 1)
end

return ChoiceBox
