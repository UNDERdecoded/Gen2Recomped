-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ LEGENDS round 31: FIELD PANELS - one place for the + modal panels drawn over the field (the RESEARCH BOARD,
-- the RAID DEN's lobby / HUD ...). A panel registers { id, isOpen(), draw(s, f, L), key(k), pad(b), touch(x, y) }; while one
-- is open it takes every key / button / tap first (PlusBoot's "-- legends31" lines) and is drawn last (PlusField's line).
-- keys: arrows / WASD, Enter / Space / Z = A, Esc / Backspace / X = B. pad: dpad + left stick (as dpad), a, b, start.

local M = {}
M.list = {}
M.stats = { keys = 0, pads = 0, taps = 0, draws = 0 }

function M.register(p)
  for i, q in ipairs(M.list) do if q.id == p.id then M.list[i] = p; return p end end
  M.list[#M.list + 1] = p
  return p
end

function M.top()
  for i = #M.list, 1, -1 do
    local p = M.list[i]
    local ok, open = pcall(p.isOpen)
    if ok and open then return p end
  end
  return nil
end

-- normalised actions: "up" | "down" | "left" | "right" | "a" | "b" | "x" | "y" | "start"
M.KEYS = { up = "up", w = "up", down = "down", s = "down", left = "left", a = "left", right = "right", d = "right",
  ["return"] = "a", kpenter = "a", space = "a", z = "a", e = "a", escape = "b", backspace = "b", x = "b", q = "b", tab = "x", r = "y" }
M.PADS = { dpup = "up", dpdown = "down", dpleft = "left", dpright = "right", a = "a", b = "b", x = "x", y = "y", start = "start", back = "b" }

function M.keypressed(key)
  local p = M.top()
  if not p then return false end
  M.stats.keys = M.stats.keys + 1
  local act = M.KEYS[key]
  if act and p.act then pcall(p.act, act, "key") end
  return true
end
function M.gamepadpressed(b)
  local p = M.top()
  if not p then return false end
  M.stats.pads = M.stats.pads + 1
  local act = M.PADS[b]
  if act and p.act then pcall(p.act, act, "pad") end
  return true
end
function M.touchpressed(id, x, y)
  local p = M.top()
  if not p then return false end
  M.stats.taps = M.stats.taps + 1
  if p.touch then pcall(p.touch, x, y) end
  return true
end
-- the left stick as a dpad (polled from the field's update while a panel is open)
function M.stick(dt)
  local p = M.top()
  if not (p and love and love.joystick) then M._stick = nil; return end
  local js = love.joystick.getJoysticks()
  local j = js and js[1]
  if not (j and j.isGamepad and j:isGamepad()) then return end
  local y = j:getGamepadAxis("lefty") or 0
  local dir = (y < -0.6 and "up") or (y > 0.6 and "down") or nil
  local st = M._stick or {}
  if dir ~= st.dir then st.dir, st.t = dir, 0.35; if dir and p.act then pcall(p.act, dir, "pad") end
  elseif dir then st.t = st.t - (dt or 0); if st.t <= 0 then st.t = 0.12; if p.act then pcall(p.act, dir, "pad") end end end
  M._stick = st
end

function M.draw(s, f, L)
  pcall(M.stick, love and love.timer and love.timer.getDelta() or 0.016)
  for _, p in ipairs(M.list) do if p.tick then pcall(p.tick) end end -- (a panel's own per-frame work, open or not: the raid's wire)
  for _, p in ipairs(M.list) do
    local ok, open = pcall(p.isOpen)
    if ok and open and p.draw then M.stats.draws = M.stats.draws + 1; local okD, err = pcall(p.draw, s, f, L); if not okD then M.lastError = tostring(err) end end
  end
end

-- a hit test helper: r = { x, y, w, h }
function M.inside(r, x, y) return r and x >= r[1] and y >= r[2] and x <= r[1] + r[3] and y <= r[2] + r[4] end

return M
