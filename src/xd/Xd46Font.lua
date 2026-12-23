-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD, ROUND 46 (XD-MENUS, -- xd46m): THE LAST LOVE-FONT SCREENS IN THE GAME'S FONT.
-- Xd29Colo (the ORRE COLOSSEUM's choose-four screen, the coupons), Xd23Map (the world map's names), XdName (the name
-- keyboard) and Xd20Chamber (the PURIFY CHAMBER's panel) print with love.graphics.print / printf; the screens that run
-- as the field's `battle` (FieldBattle18's hook) or as the app's screen skip the field's own disc-font wrapper. Their
-- draw functions are wrapped here in XdBattleHud.withDiscFont (start.dol's bitmap fonts, Xd7Ui) - the LOVE font set
-- for a call only gives the size. A screen without a cache (no fonts imported) keeps LOVE's.

local M = {}
M.ON = true
M.stats = { wrapped = 0, draws = 0 }

-- the field-like table Xd7Ui.get needs ({ cache = ... }), from a screen object
function M.fieldOf(obj)
  if type(obj) ~= "table" then return nil end
  if type(obj.f) == "table" and obj.f.cache then return obj.f end
  if obj.cache then
    obj._f46 = obj._f46 or { cache = obj.cache, index = obj.index }
    return obj._f46
  end
  return nil
end

-- wrap class[name] (a method draw(self, ...)) once
function M.wrap(class, name)
  if type(class) ~= "table" or type(class[name]) ~= "function" then return false end
  local key = "_xd46font_" .. name
  if rawget(class, key) then return false end
  rawset(class, key, true)
  local orig = class[name]
  class[name] = function(self, ...)
    local f = M.ON and M.fieldOf(self)
    if not f then return orig(self, ...) end
    M.stats.draws = M.stats.draws + 1
    return require("src.xd.XdBattleHud").withDiscFont({ f = f }, orig, self, ...)
  end
  M.stats.wrapped = M.stats.wrapped + 1
  return true
end

-- wrap a module function fn(f, L) whose first argument is the field
function M.wrapFn(mod, name)
  if type(mod) ~= "table" or type(mod[name]) ~= "function" then return false end
  local key = "_xd46font_" .. name
  if rawget(mod, key) then return false end
  rawset(mod, key, true)
  local orig = mod[name]
  mod[name] = function(f, ...)
    if not (M.ON and type(f) == "table" and f.cache) then return orig(f, ...) end
    M.stats.draws = M.stats.draws + 1
    return require("src.xd.XdBattleHud").withDiscFont({ f = f }, orig, f, ...)
  end
  M.stats.wrapped = M.stats.wrapped + 1
  return true
end

return M
