-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- WHAT PLAY OPENS (round 4): the field (field/Field) first, the round-2/3
-- viewer (ui/Viewer) one button away (VIEWER / V / gamepad BACK); the
-- viewer's WALK (J) opens the selected room in the field. One screen at a
-- time; both share the cache and the index. Leaving either goes back to the
-- launcher through the runtime host (ColosseumRuntime).

local App = {}
App.__index = App

-- opts = { version, cache, host, room, screen = "field" | "viewer" }
function App.new(opts)
  opts = opts or {}
  local self = setmetatable({ opts = opts, host = opts.host }, App)
  self.cache = opts.cache or require("src.colosseum.ColosseumCache").open(opts.version or "colosseum")
  local Import = require("src.colosseum.ColosseumImport")
  local index, err = self.cache:loadLua(Import.INDEX)
  if type(index) ~= "table" then error("the Colosseum cache has no index: " .. tostring(err), 0) end
  self.index = index
  if opts.screen == "viewer" then self:openViewer() else self:openField(opts.room, opts.entry) end -- xd2: + the entry (XdApp: the new game's first floor)
  return self
end

function App:_switch(screen)
  if self.screen and self.screen.quit then pcall(self.screen.quit, self.screen) end
  self.screen = screen
  collectgarbage("collect")
end

-- room: a room record or name (nil: the start room)
function App:openField(room, entry)
  local name = type(room) == "table" and room.name or room
  self:_switch(nil)
  self.screen = require("src.colosseum.field.Field").new({ cache = self.cache, index = self.index, host = self,
    room = name, entry = entry, quality = self.opts.quality, flags = self.flags })
  self.flags = self.screen.flags -- round 6: the story flags outlive a trip to the viewer
  self.mode = "field"
end

function App:openViewer(room)
  self:_switch(nil)
  local V = require("src.colosseum.ui.Viewer")
  self.screen = V.new({ cache = self.cache, host = self, quality = self.opts.quality })
  self.mode = "viewer"
  -- show the room the field had open
  local name = type(room) == "table" and room.name or room
  if name and self.screen.index and self.screen.index.rooms then
    for i, rec in ipairs(self.screen.index.rooms) do
      if rec.name == name then self.screen.tab = 1; self.screen.sel[1] = i; self.screen:loadSelected(); self.screen:ensureVisible(); break end
    end
  end
end

-- Leaving (a screen's BACK, or the runtime on its way out): the screen is
-- released once, then the runtime host goes back to the launcher (its own
-- quit calls this again: a no-op by then).
function App:quit()
  if self.left then return end
  self.left = true
  if self.screen and self.screen.quit then pcall(self.screen.quit, self.screen) end
  self.screen = nil
  collectgarbage("collect")
  if self.host and self.host.quit then return self.host:quit() end
end

-- every callback the runtime forwards goes to the current screen
for _, name in ipairs({ "update", "draw", "keypressed", "keyreleased", "textinput", "gamepadpressed",
  "gamepadreleased", "gamepadaxis", "focus", "visible", "touchpressed", "touchmoved", "touchreleased",
  "wheelmoved", "resize" }) do
  App[name] = function(self, ...)
    local s = self.screen
    if s and type(s[name]) == "function" then return s[name](s, ...) end
  end
end

return App
