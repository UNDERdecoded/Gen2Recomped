-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- THE BATTLE'S LINES (round 18). No love.* here.
--
-- The lines are fight_common's "fight" table (BattleImport, cached as
-- colosseum_text/fight.lua): "\1" + a code byte marks a variable. The codes'
-- meanings are RECONSTRUCTED from how the lines use them (FORMATS.md
-- "Battles"): 0x0F the POKeMON acting, 0x10 / 0x12 / 0x1E the one acted on,
-- 0x13 the player's POKeMON choosing, 0x14 / 0x15 the player's two sent out,
-- 0x16 / 0x17 the foe's two, 0x0D / 0x0E / 0x41 string buffers (a stat name,
-- "sharply", "rose!"), 0x25 the foe trainer's name, 0x28 / 0x29 a move,
-- 0x2F a number; 0x00 a new line, 0x02 / 0x03 the end of a box.
-- A variable is a POKeMON (its name), a string, { move = id } (the move's
-- name) or { msg = id } (another line, e.g. "sharply" / "rose!").

local T = {}
-- r90: a line of several boxes (Rui's Shadow reveal lines 0x7729 / 0x772A: "RUI: ..." per box, ended by 0x02 / 0x03)
-- ran into ONE box (Dolphin r90a: one box a page, A turns it). The breaks come out as "\f"; BattleApp shows one page
-- per msg event. false = the old single box.
T.PAGE90 = true

local function clean(s) return (tostring(s or ""):gsub("[\r%z]", "")) end

-- ctx: { fight = text table, common = text table, moveName = function(id) }
function T.format(ctx, id, vars, pages) -- r90: pages (BattleApp, Colosseum battles only)
  local s = ctx.fight and ctx.fight[id]
  if type(s) ~= "string" then return nil end
  vars = vars or {}
  local function val(code)
    local v = vars[code]
    if v == nil then return "" end
    if type(v) == "table" then
      if v.move then return ctx.moveName and ctx.moveName(v.move) or ("move " .. v.move) end
      if v.msg then return clean(T.format(ctx, v.msg, {}) or "") end
      if v.name then return v.name end
      return ""
    end
    return tostring(v)
  end
  local out = s:gsub("\1(.)", function(c)
    local code = c:byte()
    if code == 0x00 then return "\n" end
    if code == 0x02 or code == 0x03 then return (pages and T.PAGE90) and "\f" or "" end -- r90: the end of a box = a page break
    return val(code)
  end)
  out = clean(out):gsub("\n+$", "")
  if pages and T.PAGE90 then out = out:gsub("[\f\n]+$", ""):gsub("\n*\f\n*", "\f"):gsub("^\f+", "") end -- r90: only BETWEEN pages
  -- a buffer left empty leaves a double space / a space before a new line
  out = out:gsub("  +", " "):gsub(" \n", "\n"):gsub("\n ", "\n")
  return out
end

-- the move's name from the common text (the move row's name id)
function T.moveName(moves, common, id)
  local mv = moves and moves[id]
  local s = mv and common and common[mv.name]
  if type(s) ~= "string" then return "move " .. tostring(id) end
  return (s:gsub("\1.", ""):gsub("[%z\2-\31]", ""))
end

return T
