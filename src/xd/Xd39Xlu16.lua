-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- POKEMON XD (xd39o16): THE OPENING'S ACTORS DRAWN OPA FIRST, XLU LAST. No game data here.
--
-- SHADOW LUGIA's red eye flare (darklugia_0100 joint 35, shown by its BRANCH track with ColosseumImport.CHARVIS15) is an
-- XLU billboard: render mode 0x60006011 (XLU, NO_ZUPDATE), PEDesc z compare LEQUAL with no z update, additive
-- (SRCALPHA, ONE). The field drew every actor whole and then the room's XLU parts (render/XluPass77), the floor's star
-- sky among them (models/Sky23): the sky, depth-tested against a buffer the flare never wrote, painted over the halo
-- everywhere except where LUGIA's opaque head had written depth - the flare showed only as a tint on the head.
-- FROM CODE (render/XluPass77, the game's two passes): every OPA part, then every XLU part. Here, on a floor with the
-- opening's rig (Xd16Opening.rigOf), the actors draw their OPA parts with the room's, and their XLU parts after the
-- room's XLU (RECONSTRUCTED: the room's XLU before the characters' within the XLU pass, as the halo over the sky in
-- Dolphin l11c3 / l11c4 shows). Other floors (and Colosseum: this module is XD-only) unchanged. XD16XLU=0 = before.

local M = { ON = true }
M.stats = { opa = 0, xlu = 0 }
-- xd39o20, FROM CODE (render/XluPass77, the game's two passes): the OPA-then-XLU actor split on EVERY XD floor, not only the
-- opening's (a field index with game "xd"; Colosseum floors never match). XD20XLU=0 = opening floors only (round 16).
M.ALL20 = not (os and os.getenv and os.getenv("XD20XLU") == "0")

local function copy(opts, pass)
  local o = {}
  for k, v in pairs(opts or {}) do o[k] = v end
  o.pass = pass
  return o
end

-- the actors' opts for the first draw: a copy with pass "opa" on an opening floor; nil = the old one-call draw
function M.opa(f, opts)
  if not M.ON or (os and os.getenv and os.getenv("XD16XLU") == "0") then return nil end
  local s = f and f.scripts
  local xd20 = M.ALL20 and f and f.index and f.index.game == "xd" -- xd39o20: every XD floor (the game's OPA-then-XLU passes are not opening-only)
  local O = package.loaded["src.xd.Xd16Opening"]
  if not xd20 and not (s and O and O.ON) then return nil end
  local ok, rig = true, xd20
  if not xd20 then ok, rig = pcall(O.rigOf, s) end
  if not (ok and rig) then return nil end
  M.stats.opa = M.stats.opa + 1
  return copy(opts, "opa")
end

-- after the room's XLU parts: the actors' XLU parts (same pose; FieldActor:draw poses again at the same frame)
function M.last(f, vp, view, opts)
  local o = copy(opts, "xlu")
  for _, n in ipairs(f.npcs or {}) do n:draw(vp, view, o) end
  if f.player and not f.playerHidden then f.player:draw(vp, view, o) end
  M.stats.xlu = M.stats.xlu + 1
end

return M
