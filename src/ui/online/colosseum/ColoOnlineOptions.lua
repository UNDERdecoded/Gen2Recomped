-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- COLOSSEUM'S OWN ONLINE OPTIONS (online round 6): what only Colosseum has,
-- each row with a line saying what it does (the shared OnlineSettings page
-- keeps the network options every game has: port, relay, hub, name, ...).
--
--   GEN 3 LINKS  trades and battles with RUBY / SAPPHIRE / EMERALD / FIRERED /
--                LEAFGREEN (ColoGen3; default OFF)
--   NAME TAGS    the other players' names over their heads: ALL / OFF
--   MY NAME      in worlds: SHOWN (the online name) / HIDDEN ("TRAINER": the
--                other players never see the name; trades / battles still
--                carry the OT name, as the games do)
--   LOBBY TRIP   what LINK > GO TO THE LOBBY does (an explanation)
--   WES WEARS    round 7: MY LOOK on Wes himself in the field (OFF = the
--                game's own Wes; the others see the look either way)
--
-- Stored with the other online keys in online/colosseum.json (ColoOptions):
-- coloGen3, coloTags ("all" | "off"), coloAnon (true = hidden).
-- RECONSTRUCTED: the options themselves (the game has no online play).
-- No game data in this file.

local M = {}
M.ANON_NAME = "TRAINER"

local function O() return require("src.colosseum.online.ColoOptions") end
local function opt() local ok, o = pcall(function() return O().online() end) return ok and o or {} end

function M.tagsOn() return opt().coloTags ~= "off" end
function M.anon() return opt().coloAnon == true end
function M.selfLook() return opt().coloSelfLook == true end -- round 7 (default OFF)

-- the name a world shows for this player
function M.worldName(name)
  if M.anon() then return M.ANON_NAME end
  return name
end

local function set(k, v) pcall(function() O().online()[k] = v; O().save() end) end

M.HELP = {
  gen3 = "Trade and battle with RUBY, SAPPHIRE, EMERALD, FIRERED and LEAFGREEN. They host the battles: enter your friend's BATTLE code. SHADOW POKeMON stay here.",
  tags = "Show the other players' names over their heads.",
  anon = "HIDDEN: other players in a world see TRAINER instead of your name.",
  selfLook = "ON: Wes wears your MY LOOK in the field too. OFF: the game's own Wes (other players see your look either way). Saving a look in MY LOOK turns this ON (ALL ORIGINAL + SAVE turns it OFF).",
  trip = "LINK > GO TO THE LOBBY takes you to Pyrite Colosseum's counter to trade or battle. Your story and your place wait for you: LEAVE THE LOBBY or any door out brings you back.",
  back = "Back to the LINK menu.",
}

-- the rows (pure over the options; act(co) changes them)
function M.rows()
  local G3 = require("src.colosseum.online.ColoGen3")
  return {
    { id = "gen3", label = "GEN 3 LINKS", value = G3.enabled() and "ON" or "OFF", on = G3.enabled(), help = M.HELP.gen3,
      act = function() G3.setEnabled(not G3.enabled()) end },
    { id = "tags", label = "NAME TAGS", value = M.tagsOn() and "ALL" or "OFF", on = M.tagsOn(), help = M.HELP.tags,
      act = function() set("coloTags", M.tagsOn() and "off" or "all") end },
    { id = "anon", label = "MY NAME", value = M.anon() and "HIDDEN" or "SHOWN", on = not M.anon(), help = M.HELP.anon,
      act = function() set("coloAnon", not M.anon()) end },
    { id = "selfLook", label = "WES WEARS", value = M.selfLook() and "MY LOOK" or "HIS OWN", on = M.selfLook(), help = M.HELP.selfLook,
      act = function() set("coloSelfLook", not M.selfLook()) end },
    { id = "trip", label = "LOBBY TRIP", value = "?", help = M.HELP.trip, info = true },
    { id = "back", label = "BACK", help = M.HELP.back, back = true },
  }
end

-- the window (ColoScreens' list style); co = ColoOnline
function M.screen()
  local S = require("src.ui.online.colosseum.ColoScreens")
  local U = require("src.ui.online.colosseum.ColoUi")
  local self = { kind = "colooptions", modal = true, sel = 1, t0 = (love and love.timer and love.timer.getTime()) or 0 }
  local function rows()
    local out = {}
    for _, r in ipairs(M.rows()) do
      local row = { label = r.label, value = r.value, id = r.id, help = r.help }
      if r.on ~= nil then row.valueColor = r.on and U.GREEN or U.DIM end
      out[#out + 1] = row
    end
    return out, M.rows()
  end
  self.rows = function() return (rows()) end
  local function choose(co, i)
    local _, raw = rows()
    local r = raw[i]
    if not r then return end
    if r.back then co:sound("cancel"); co:pop(self) return end
    if r.info then co:sound("decide"); co:push(S.info(r.label, r.help)) return end
    co:sound("decide")
    r.act()
    if r.id == "anon" or r.id == "gen3" then pcall(function() co:optionsChanged() end) end
  end
  function self.button(_, co, b)
    local list = rows()
    if b == "up" or b == "down" then
      self.sel = ((self.sel - 1 + (b == "up" and -1 or 1)) % #list) + 1
      co:sound("move")
    elseif b == "a" then choose(co, self.sel)
    elseif b == "b" then co:sound("cancel"); co:pop(self) end
  end
  function self.tap(_, co, x, y)
    for _, r in ipairs(self.rects or {}) do
      if x >= r.x and x < r.x + r.w and y >= r.y and y < r.y + r.h then
        if self.sel == r.i then choose(co, r.i) else self.sel = r.i end
        return true
      end
    end
    return false
  end
  function self.draw(_, co, ctx)
    local list = rows()
    if self.sel > #list then self.sel = #list end
    local x0, y0, x1, y1 = U.space(ctx)
    local w = math.min(460, x1 - x0 - 40)
    local lx, ly = x1 - w - 24, math.max(y0 + 20, 40)
    local t = ((love and love.timer and love.timer.getTime()) or 0) - self.t0
    local rects, h = U.list(ctx, lx, ly, w, "COLOSSEUM ONLINE", list, self.sel, t)
    self.rects = rects
    -- what the chosen row does, wrapped under the list
    local help = list[self.sel] and list[self.sel].help
    if help then
      local lines = U.wrap(ctx, help, w - 44, 0.85)
      local lh = U.lineHeight(ctx, 0.85) + 2
      local hh = 20 + math.min(5, #lines) * lh
      U.window(ctx, lx, ly + h + 6, w, hh, t)
      for i = 1, math.min(5, #lines) do U.text(ctx, lines[i], lx + 22, ly + h + 16 + (i - 1) * lh, U.WHITE, { scale = 0.85 }) end
    end
  end
  return self
end

return M
