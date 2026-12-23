-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD: THE MENU NATIVES (round 20, XD-MENUS). No love.* here.
--   40.39 (shop) the MART: 0x801C366C -> 0x80063204 keeps the shop id (r13 - 0x5528) and
--     enters the menu floor 0x3A4; the script waits until it is left (Xd20MenuMart);
--   38.38 (floor) a menu floor: 0x801C1090 -> 0x80125BC4 (floor); the common script's
--     use_pcbox (function 14) passes 913 = the PC (Xd20MenuPc); 38.39 / 38.40 enter 0x3A6 /
--     0x3A3 (the Purify Chamber's two screens, M5_labo_1F ev_relive / ev_relive_chart: not
--     ported, logged).
-- Installed by Xd20Menu.install (Xd7Ui) on the field's script host: the class's natives are
-- wrapped once and the running VM's table is patched.

local N = { stats = { marts = 0, pcs = 0, other = 0 } }
N.PC_FLOOR = 913
N.CHAMBER = { [39] = 0x3A6, [40] = 0x3A3 }

local function num(v) if v and type(v.v) == "number" then return v.v end return 0 end
local function A(n, k) return num(n.top(k)) end

-- open a bag screen and block the thread until it is closed
local function openWait(s, th, kind, start)
  return s:wait(th, "menu", function(w)
    local bag = s.f and s.f.bag
    if not bag or bag.ui then w.closed = true; s:log(kind .. " (20): the field menu is busy"); return end
    local ok, err = pcall(start, bag, w)
    if not ok then w.closed = true; s:log(kind .. " (20) failed: " .. tostring(err)) end
  end, function(w) return w.closed or (w.opened and not (s.f.bag and s.f.bag.ui)) end)
end
N.openWait = openWait

function N.natives(s, nat)
  local function cls(c) nat[c] = nat[c] or {}; return nat[c] end
  cls(40)[39] = function(_, th, n)
    local shop = A(n, 1)
    return openWait(s, th, "mart", function(bag, w)
      if require("src.xd.Xd20MenuMart").open(bag, shop) then w.opened = true; N.stats.marts = N.stats.marts + 1 else w.closed = true end
    end)
  end
  cls(38)[38] = function(_, th, n)
    local floor = A(n, 1)
    if floor ~= N.PC_FLOOR then N.stats.other = N.stats.other + 1; s:log(("38.38 menu floor %d (20): not ported"):format(floor)); return 0 end
    return openWait(s, th, "pc", function(bag, w)
      if require("src.xd.Xd20MenuPc").open(bag) then w.opened = true; N.stats.pcs = N.stats.pcs + 1 else w.closed = true end
    end)
  end
  for fn, floor in pairs(N.CHAMBER) do
    cls(38)[fn] = function() N.stats.other = N.stats.other + 1; s:log(("38.%d menu floor 0x%X (20): the Purify Chamber is not ported"):format(fn, floor)); return 0 end
  end
end

function N.install(field)
  local s = field and field.scripts
  if not s then return end
  local okX, XS = pcall(require, "src.xd.XdFieldScripts")
  if okX and type(XS) == "table" and not XS._xd20m then
    XS._xd20m = true
    local oNat = XS.natives
    XS.natives = function(self)
      local nat = oNat(self)
      pcall(N.natives, self, nat)
      return nat
    end
  end
  local vm = s.vm
  if vm and type(vm.natives) == "table" and not rawget(vm.natives, "_xd20m") then
    rawset(vm.natives, "_xd20m", true)
    pcall(N.natives, s, vm.natives)
  end
end

return N
