-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- ROUND 46: AFTER THE CREDITS - the credits floor's native Main / Post (round 45 left the screen
-- black with the input held).
--
-- FROM CODE (start.dol, the floor row's native Main 0x80035F64, Post 0x80035F34):
--   * Main waits while the movie plays (0x801E1874), then 0x80165A20 (1, 0, 0x7F) (the
--     song slot's request, as the Pre's (song, 0, 0x7F) - here song 1);
--   * when the game's process is the story's (0x8011394C = 0x76) and flag 0x476 is set: flag
--     0x478 is set, save area 1 gets three words (fields 5 = 2, 7 = 1, 8 = 1: 0x80135030),
--     0x8012A450 (0, 0x18, 1); then a loop: message 0x444C ("save your progress?") with the
--     YES / NO window at (0x3C, 0xAA) (0x8001E074); YES -> the card save (0x801D0748 (3, 2, 0));
--     a card holding another game's file asks 0x3C02 (overwrite?) first; the loop ends when the
--     save went through or NO was picked; the window closes (0x801069FC (1));
--   * then process 2 (0x80113828 (2, 1)): the title;
--   * Post: fade out 0.5 (0x801C41C8 (3, ...)).
-- The port: the same question over a black screen, YES = the field's own save (the port's card is
-- always this game's, so 0x3C02 never shows), then the front end's title (front/FrontEnd: a new
-- one on the runtime's host, also when the launcher's TITLE SCREEN option skipped it at launch),
-- else (no front-end import) the field stays on the black screen with the input held.
-- RECONSTRUCTED: the three save-area words are kept as one "cleared" mark in the field state;
-- song 1's request is taken as "the music stops".
local M = { ENABLED = true }
M.MSG_SAVE = 0x444C
M.FLAG_IF, M.FLAG_SET = 0x476, 0x478
M.stats = { asked = 0, saved = 0, no = 0, title = 0, flagSet = 0 }

local function scriptsOf(f) return f and f.scripts end

-- the question loop; done() after it
function M.ask(f, done)
  local ev = f.events
  if not ev then return done() end
  M.stats.asked = M.stats.asked + 1
  local ok = ev:openText(M.MSG_SAVE, nil, function()
    ev:openChoice(function(pick)
      if pick == 0 then
        local s = scriptsOf(f)
        local shop = s and s.shop
        -- round 47: the player's YES is the card save itself (0x801D0748), never held: through
        -- SaveRules43's explicit path (in play the casino's scene was still busy, the save was held
        -- and then dropped when the field quit for the title)
        if shop and shop.save then
          local okR, SR = pcall(require, "src.colosseum.field.SaveRules43")
          if okR and SR and SR.explicit then pcall(SR.explicit, shop.save, shop) else pcall(shop.save, shop) end
        end
        M.stats.saved = M.stats.saved + 1
      else
        M.stats.no = M.stats.no + 1
      end
      done()
    end)
  end)
  if not ok then done() end
end

-- process 2: the title (a new front end on the runtime's host), when there is one
function M.toTitle(f)
  local app = f and f.host
  local rt = app and app.opts and app.opts.host
  local okF, FE = pcall(require, "src.colosseum.front.FrontEnd")
  if not (okF and FE and rt and app.opts and app.opts.cache) then M.stats.why = "no host / cache"; return false end -- cpchase1b: why (diagnosis)
  local okN, fe = pcall(FE.new, app.opts, require("src.colosseum"), rt)
  if not (okN and fe) or fe.noFront then -- cpchase1b (CPLUS-WRECK-6: false after a + run's post-montage save -> black screen):
    -- retry with the runtime host's own new-game opts (the prologue's form: the field's opts can carry a + session's cache
    -- wrapper the front end's importer can't read); only reached when the first try failed, so the vanilla path is unchanged
    M.stats.why = okN and (fe and "no front doc" or "nil") or tostring(fe)
    local o2 = { version = rt.version, cache = rt.cache or app.opts.cache, root = rt.cache or app.opts.cache, host = rt }
    local ok2, fe2 = pcall(FE.new, o2, require("src.colosseum"), rt)
    if not (ok2 and fe2) or fe2.noFront then return false end
    fe = fe2; M.stats.retry = (M.stats.retry or 0) + 1
  end
  pcall(function() require("src.colosseum.ColosseumMusic").stop() end)
  pcall(fe.go, fe, "title")
  rt.game = fe
  pcall(function() if app.screen and app.screen.quit then app.screen:quit() end end)
  M.stats.title = M.stats.title + 1
  return true
end

-- after the movie: Main's steps
function M.after(f)
  if f.after46 then return end
  f.after46 = { t = 0 }
  pcall(function() require("src.colosseum.ColosseumMusic").stop() end)
  local s = scriptsOf(f)
  local flags = s and s.flags
  if flags and flags:test(M.FLAG_IF) then
    flags:set(M.FLAG_SET, 1)
    M.stats.flagSet = M.stats.flagSet + 1
    local st = s.shop and s.shop.st
    if st then st.cleared46 = (st.cleared46 or 0) + 1 end
  end
  -- the field's text and choice draw over black while the question is up
  f.ending45 = nil
  f.black46 = true
  M.ask(f, function()
    f.after46.asked = true
    if not M.toTitle(f) then
      f.ended46 = true
      -- cpchase1b: no title could be built - start the game again from the runtime (as the prologue does without a front
      -- end) instead of leaving the screen black; the save above is already written
      pcall(function()
        local rt = f.host and f.host.opts and f.host.opts.host
        if rt and not rt.game46 then
          rt.game46 = true
          local real = require("src.colosseum")
          local okG, g = pcall(real.newGame, { version = rt.version, cache = rt.cache or f.host.opts.cache, root = rt.cache or f.host.opts.cache, host = rt })
          if okG and g then rt.game = g; M.stats.restart = (M.stats.restart or 0) + 1; if f.host.screen and f.host.screen.quit then pcall(f.host.screen.quit, f.host.screen) end end
        end
      end)
    end
  end)
end

function M.hook(f)
  if f._ending46hook then return end
  f._ending46hook = true
  local oUpdate, oDraw3d, oKey = f.update, f.draw3d, f.keypressed
  f.update = function(self, dt, ...)
    local e = self.ending45
    if e and e.done and not self.after46 then M.after(self) end
    if self.black46 then
      local ev = self.events
      if ev and ev.box and ev.updateBox then pcall(ev.updateBox, ev, dt) end
      pcall(function() require("src.colosseum.ColosseumAudio").update() end)
      return
    end
    return oUpdate(self, dt, ...)
  end
  f.draw3d = function(self, L, ...)
    if self.black46 then
      local g = love.graphics
      g.setColor(0, 0, 0, 1)
      g.rectangle("fill", L.view.x, L.view.y, L.view.w, L.view.h)
      g.setColor(1, 1, 1, 1)
      return
    end
    return oDraw3d(self, L, ...)
  end
  f.keypressed = function(self, key, ...)
    if self.black46 then
      local ev = self.events
      if ev and (ev.box or ev.choiceBox) then return oKey(self, key, ...) end
      return
    end
    return oKey(self, key, ...)
  end
end

function M.install()
  if M.installed or not M.ENABLED then return end
  local okE, E45 = pcall(require, "src.colosseum.field.Ending45")
  if not okE then return end
  M.installed = true
  local oStart = E45.start
  E45.start = function(f, ...)
    local r = oStart(f, ...)
    if r then M.hook(f) end
    return r
  end
end

return M
