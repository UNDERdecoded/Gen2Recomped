-- Windowed vs borderless (desktop) fullscreen.
--
-- Persisted as save.options.videoMode.  Applied from OptionsMenu and on
-- boot via Game:applyOptions.  No-ops on mobile and in headless stubs
-- that lack love.window.

local VideoMode = {}

VideoMode.MODES = { "windowed", "borderless" }
VideoMode.DEFAULT = "windowed"

local LABELS = {
  windowed = "WINDOWED",
  borderless = "BORDERLESS",
}

function VideoMode.normalize(mode)
  if mode == "borderless" then return "borderless" end
  return VideoMode.DEFAULT
end

function VideoMode.modeLabel(mode)
  return LABELS[VideoMode.normalize(mode)] or LABELS[VideoMode.DEFAULT]
end

function VideoMode.isMobile()
  if not love or not love.system or not love.system.getOS then return false end
  local osName = love.system.getOS()
  return osName == "Android" or osName == "iOS"
end

-- Cycle windowed <-> borderless (dir ignored; two modes).
function VideoMode.cycle(mode, _dir)
  return VideoMode.normalize(mode) == "borderless" and "windowed" or "borderless"
end

-- Push the mode into the live window.  Safe when love.window is missing.
function VideoMode.apply(mode)
  if VideoMode.isMobile() then return end
  -- the PS5 window is always the full-screen TV output
  if require("src.core.Platform").isPS5() then return end
  if not love or not love.window or not love.window.setFullscreen then return end
  mode = VideoMode.normalize(mode)
  -- hgfollow1: RE-APPLYING THE MODE THE WINDOW IS ALREADY IN CHANGES NOTHING.
  -- Every options screen re-applies all of them on any change
  -- (Game:applyOptions -- HGSS's FRAME row, PERFORMANCE, the Gen 3 / 4 / 5
  -- option screens). A redundant setFullscreen is a mode switch the driver
  -- may act on, so only a window that is not yet in the asked-for state is
  -- touched -- and a fullscreen window that is not the desktop's size (the
  -- "shrunk into the top-left" report) is put right. The shrink itself was
  -- FAITHFUL RES re-locking on that re-apply (FaithfulRes.applyOptions).
  local state = VideoMode.windowState()   -- hgfollow1
  if mode == "borderless" then
    if state and state.fullscreen and state.fstype == "desktop" and state.fits then
      return   -- hgfollow1: already borderless at the desktop's size
    end
    if state and state.fullscreen and not state.fits then
      love.window.setFullscreen(false)   -- hgfollow1: repair a shrunken one
    end
    -- "desktop" = borderless fullscreen matching the display
    love.window.setFullscreen(true, "desktop")
  else
    if state and not state.fullscreen then return end   -- hgfollow1
    love.window.setFullscreen(false)
  end
end

-- hgfollow1: what the live window is -- fullscreen?, its type, and whether its
-- size is the desktop's (nil when the window API cannot say)
function VideoMode.windowState()
  local w = love and love.window
  if not (w and w.getFullscreen) then return nil end
  local okF, fs, fstype = pcall(w.getFullscreen)
  if not okF then return nil end
  local state = { fullscreen = fs and true or false, fstype = fstype, fits = true }
  if fs and w.getMode and w.getDesktopDimensions then
    local okM, ww, wh, flags = pcall(w.getMode)
    local okD, dw, dh = pcall(w.getDesktopDimensions, okM and flags and flags.display or nil)
    if okM and okD and ww and wh and dw and dh and dw > 0 and dh > 0 then
      state.fits = (ww >= dw and wh >= dh)
    end
  end
  return state
end

-- small1: the normal desktop window (conf.lua's starting size and floor).
VideoMode.NORMAL_W, VideoMode.NORMAL_H = 1024, 768   -- small1
VideoMode.MIN_W, VideoMode.MIN_H = 480, 360   -- small1

-- small1: put a WINDOWED window back to a normal, resizable size after a
-- FAITHFUL RES lock -- at least NORMAL_W x NORMAL_H (capped to fit the
-- desktop), never smaller than it already is. Returns true when it resized.
function VideoMode.restoreSize()   -- small1
  if VideoMode.isMobile() then return false end
  if require("src.core.Platform").isPS5() then return false end
  local win = love and love.window
  if not (win and win.getMode and win.setMode) then return false end
  if win.getFullscreen then
    local okF, fs = pcall(win.getFullscreen)
    if okF and fs then return false end
  end
  local cw, ch, flags = win.getMode()
  flags = flags or {}
  local w, h = VideoMode.NORMAL_W, VideoMode.NORMAL_H
  if win.getDesktopDimensions then
    local okD, dw, dh = pcall(win.getDesktopDimensions, flags.display)
    if okD and dw and dh and dw > 0 and dh > 0 then
      w = math.min(w, math.floor(dw * 0.9))
      h = math.min(h, math.floor(dh * 0.9))
    end
  end
  local resizable = flags.resizable
  w, h = math.max(cw or 0, w), math.max(ch or 0, h)
  if w == cw and h == ch and resizable then return false end
  flags.fullscreen = false
  flags.resizable = true
  flags.minwidth, flags.minheight = VideoMode.MIN_W, VideoMode.MIN_H
  flags.x, flags.y = nil, nil   -- re-centre the grown window
  win.setMode(w, h, flags)
  return true
end

function VideoMode.applyOptions(opts)
  VideoMode.apply(opts and opts.videoMode)
end

return VideoMode
