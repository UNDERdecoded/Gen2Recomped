-- Round 144: the figurine gallery's fades as the cartridge runs them (src/subtask.c MenuFadeIn / Subtask_FadeIn /
-- Subtask_Exit / Subtask_FadeOut / Subtask_Die, src/menu/figurineMenu.c FigurineMenu_080A4608 / _ExitMenu,
-- FigurineMenu0_Type1 / FigurineMenu1_ViewAllFigurines).  Round 32's Menu32 opened at once with its own
-- 8-frame black fade-in and closed at once (SIMPLIFIED there).
--
-- CARTRIDGE BEHAVIOUR:
--   * Opening (the capsule machine's MenuFadeIn(7, n), Carlov's browse): SetFade(FADE_IN_OUT | FADE_INSTANT, $20)
--     -- the field, frozen (GAMEMAIN_SUBTASK runs only Subtask_FadeIn), goes black over 8 frames; then Subtask_Init
--     and FigurineMenu_080A4608's SetFade(FADE_INSTANT, 8): the gallery fades in from black over 32 frames, and
--     FigurineMenu0_Type1 / FigurineMenu1_ViewAllFigurines wait for gFadeControl.active == 0 (no keys, no capsule).
--   * Closing (FigurineMenu_ExitMenu): SetBgmVolume($100), SFX_MENU_CANCEL, ClearRoomFlag(2) at once, then
--     Subtask_Exit: the gallery goes black over 8 frames; Subtask_FadeOut puts the field back and
--     SetFadeInverted($20) fades it in over 8 frames while Subtask_Die keeps every entity still (Menu144's
--     pauseFadeIn144).
-- Code constants only (fade speeds).  OFF = the round-143 behaviour.  No R27A hook names are exported: the wraps
-- are installed on Figurines (whose own `frame` / `draw` stay R27A's hooks).
local M = { OFF = false, stats = { opened = 0, closed = 0 } }

M.FADE_OUT_SPEED = 0x20 -- MenuFadeIn / Subtask_Exit / SetFadeInverted: 8 frames
M.MENU_FADE_IN = 32     -- FigurineMenu_080A4608's SetFade(FADE_INSTANT, 8): 256 / 8 frames
M.EXIT_FRAMES = 8       -- Subtask_Exit

local function black(a)
  if a <= 0 or not (love and love.graphics and love.graphics.rectangle) then return end
  local g = love.graphics
  g.setColor(0, 0, 0, math.min(1, a))
  g.rectangle("fill", 0, 0, 240, 160)
  g.setColor(1, 1, 1, 1)
end
M.black = black

function M.install()
  local okF, F = pcall(require, "src.zelda.tmc.Figurines")
  if not okF or type(F) ~= "table" or F.r144 or not F.Menu32 then return end
  F.r144 = true
  local Menu32 = F.Menu32
  local open0, frame0 = F.openMenu, F.frame
  local update0, render0, exit0 = Menu32.update, Menu32.render, Menu32.exit
  M.orig = { openMenu = open0, frame = frame0, update = update0, render = render0, exit = exit0 }

  -- MenuFadeIn: the field goes black first; the gallery opens when the screen is black
  F.openMenu = function(f, which)
    if M.OFF then return open0(f, which) end
    f.figPre144 = { which = which }
    f:fade("out", false, M.FADE_OUT_SPEED)
    return nil
  end

  F.frame = function(f, input)
    if not M.OFF and f.figPre144 then
      if (f.fadeLevel or 1) >= 1 then
        local which = f.figPre144.which
        f.figPre144 = nil
        local m = open0(f, which)
        -- the gallery draws its own fade from black; the field's own fade is cleared under it
        f.fadeLevel, f.fadeTarget = 0, 0
        if m then m.fade144 = M.MENU_FADE_IN; m.fadeIn = 2 end
        M.stats.opened = M.stats.opened + 1
      end
      return true
    end
    return frame0(f, input)
  end

  function Menu32:update(input)
    if M.OFF then return update0(self, input) end
    local f = self.field
    if self.exit144 then
      -- Subtask_Exit: black over 8 frames with the gallery under it, then the field back, frozen while it fades in
      self.exit144 = self.exit144 + 1
      if self.exit144 >= M.EXIT_FRAMES then
        if f.figMenu32 == self then f.figMenu32 = nil end
        f.fadeLevel, f.fadeTarget = 1, 1
        f:fade("in", false, M.FADE_OUT_SPEED)
        f.pauseFadeIn144 = true
        M.stats.closed = M.stats.closed + 1
      end
      return
    end
    if (self.fade144 or 0) > 0 then
      -- gFadeControl.active: Menu32's own `fadeIn > 0` gate keeps the keys and the capsule waiting
      self.fade144 = self.fade144 - 1
      self.fadeIn = (self.fade144 > 0) and 2 or 1
    end
    return update0(self, input)
  end

  function Menu32:render()
    if M.OFF or (not self.fade144 and not self.exit144) then return render0(self) end
    local keep = self.fadeIn
    self.fadeIn = 0
    local ok, err = pcall(render0, self)
    self.fadeIn = keep
    if (self.fade144 or 0) > 0 then black(self.fade144 / M.MENU_FADE_IN) end
    if self.exit144 then black(self.exit144 / M.EXIT_FRAMES) end
    if not ok then error(err, 0) end
  end

  function Menu32:exit()
    if M.OFF then return exit0(self) end
    local f = self.field
    exit0(self) -- SetBgmVolume($100), SFX_MENU_CANCEL, ClearRoomFlag(2)
    f.figMenu32 = self
    self.exit144 = 0
  end
end

M.install()
return M
