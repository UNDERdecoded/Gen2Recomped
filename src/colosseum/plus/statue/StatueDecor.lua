-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ CPLUS-STATUES-2 ("-- cpstat2"; USER: "Make them unlocksble items for bases too"): the POKeMON STATUES as ORRE
-- OUTPOST DECOR. One build per pedestal family x shape (the catalog statues.<fam>_<shape>, CPLUS-STATUES-1), made at a
-- WORKBENCH like other decor (DECOR chip), placed like furniture (snap / collision / turn). The POKeMON on top is chosen per
-- placement from the species the player has CAUGHT (the P*DA dex record + party + PC; legendaries once caught), with a
-- PURIFIED variant (a violet rim) for a species the player has purified a Shadow of. A on a placed pedestal reopens the
-- choice (its plaque first).
--   * UNLOCKS through play (M.UNLOCK): a family's recipes are HIDDEN (OutpostB13.hiddenId) until its rule holds; each unlock
--     arrives as a P*DA mail (PlusMail's "-- cpstat2" lines: refs "cpstat2.<fam>"), the first one (an intro listing every
--     open style) once the player owns an outpost.
--   * SAVE (additive, old-save safe): a placed piece keeps `sp` (the disc species index, as the party holds it) and `sh`
--     (purified); OutpostState.clean keeps both; a piece without sp = an empty pedestal (cpstat1.decor_empty).
--   * ONLINE: OB2 / OBP1 carry sp / sh (OutpostNet, OutpostBlueprint, OutpostPeer1); a visitor whose cache lacks the model
--     sees the pedestal alone (StatueField.make -> nil).
--   * DRAWN: plus/statue/StatueField.make (the disc model, frozen, StatueMat) on the pedestal actor's top, in the road's
--     decor list (removed with the piece).
local P = require("src.colosseum.plus.statue.StatuePlaces")

local M = {}
M.stats = { attached = 0, missing = 0, mails = 0, picks = 0, hidden = 0 }

-- ---- the builds ------------------------------------------------------------------------------------------------------------
-- the families in menu order and their shapes (= catalog/statues.lua: ruin only for the five stone-like families)
M.FAMILIES = { "stone", "wood", "sand", "steel", "bronze", "obsidian", "ice", "alloy", "crystal", "marble", "gold" }
M.SHAPES = {
  stone = { "round", "square", "tiered", "ruin" }, marble = { "round", "square", "tiered", "ruin" }, sand = { "round", "square", "tiered", "ruin" },
  crystal = { "round", "square", "tiered", "ruin" }, obsidian = { "round", "square", "tiered", "ruin" },
  bronze = { "round", "square", "tiered" }, steel = { "round", "square", "tiered" }, gold = { "round", "square", "tiered" },
  ice = { "round", "square", "tiered" }, wood = { "round", "square", "tiered" }, alloy = { "round", "square", "tiered" },
}
M.NAME = { stone = "GRANITE", wood = "CARVED WOOD", sand = "SANDSTONE", steel = "STEEL", bronze = "BRONZE", obsidian = "VOLCANIC GLASS",
  ice = "FROSTED ICE", alloy = "CIPHER ALLOY", crystal = "VIOLET CRYSTAL", marble = "MARBLE", gold = "GILDED" }
-- materials (the round / square cost; tiered x1.5, ruin x0.75, rounded up)
M.COST = {
  stone = { stone = 8 }, wood = { wood = 4, plank = 4 }, sand = { stone = 4, sand = 6 }, steel = { steel = 3, metal = 2 },
  bronze = { metal = 4, ore = 4 }, obsidian = { stone = 6, coal = 4, glass = 2 }, ice = { glass = 6, stone = 2 },
  alloy = { steel = 2, metal = 4, glass = 2 }, crystal = { glass = 4, emerald = 2 }, marble = { stone = 10, glass = 2 },
  gold = { metal = 6, diamond = 2 },
}
M.SHAPE_K = { round = 1, square = 1, tiered = 1.5, ruin = 0.75 }

function M.idOf(fam, shape) return "st_" .. fam .. "_" .. shape end
function M.costOf(fam, shape)
  local out = {}
  for k, n in pairs(M.COST[fam] or {}) do out[k] = math.max(1, math.ceil(n * (M.SHAPE_K[shape] or 1))) end
  return out
end

-- one OutpostData build row per family x shape (origin = the footprint's middle at the bottom; FRONT = the plaque = +Z)
function M.builds()
  local out = {}
  for _, fam in ipairs(M.FAMILIES) do
    for _, shape in ipairs(M.SHAPES[fam]) do
      local s = { fam = fam, shape = shape }
      local half, top = P.half(s), P.top(s)
      local w = half * 2
      out[#out + 1] = { id = M.idOf(fam, shape), name = ("%s STATUE (%s)"):format(M.NAME[fam], shape:upper()), piece = P.piece(s),
        w = w, d = w, h = top, grid = 8, layer = "object", solid = true, cat = "DECOR", act = "statue",
        statue = true, fam = fam, shape = shape, top = top, half = half,
        boxes = { { -half + 0.5, 0, -half + 0.5, half - 0.5, top, half - 0.5 } } }
    end
  end
  return out
end

-- applied onto OutpostData by its "-- cpstat2" line (pure: no love.*)
function M.extend(D)
  M.BUILDS = M.builds()
  for _, b in ipairs(M.BUILDS) do
    if not D.BUILD[b.id] then D.BUILDS[#D.BUILDS + 1] = b; b.ix = #D.BUILDS; D.BUILD[b.id] = b end
    if not D.RECIPE[b.id] then
      local r = { id = b.id, at = "bench", need = M.costOf(b.fam, b.shape), out = { "b:" .. b.id, 1 }, statue = true }
      D.RECIPES[#D.RECIPES + 1] = r; r.ix = #D.RECIPES; D.RECIPE[b.id] = r
    end
    D.RECIPE_LVL[b.id] = 1 -- (the family's own unlock gates them, not the builder level)
  end
  D.STATUE = M
  M.hookB13()
  return D
end

-- ---- unlocks -----------------------------------------------------------------------------------------------------------------
-- rule: { start = true } | { quest = id } (that quest done) | { flag = "ns.k" } | { any = { ... } } | { all = { ... } }
M.UNLOCK = {
  stone = { start = true }, wood = { start = true },
  sand = { any = { { quest = "gym1" }, { flag = "hm.badge_1" } } },                         -- the Pyrite Ore Hall's badge (the desert circuit opens)
  steel = { any = { { quest = "gym2" }, { flag = "hm.badge_2" } } },                        -- the steel gym (the rail yard)
  bronze = { any = { { quest = "gym2" }, { flag = "hm.badge_2" } } },
  obsidian = { any = { { quest = "gym5" }, { flag = "hm.badge_5" }, { quest = "lq04" } } }, -- the Ember Station badge, or the volcano legendary
  ice = { any = { { quest = "gym7" }, { flag = "hm.badge_7" } } },                          -- the ice house badge
  alloy = { any = { { quest = "i3" }, { flag = "i3.beat_brask" } } },                       -- a Cipher lab cleared (the I3 lab)
  crystal = { any = { { quest = "i9" }, { flag = "i9.done" } } },                            -- the I9 mine (the Heart of Orre)
  marble = { any = { { flag = "league.beat_e4_kaela" }, { flag = "league.champion" } } },   -- the league's first hall
  gold = { any = { { flag = "league.champion" }, { quest = "elite" } } },                   -- the Champion
}
-- how each unlocks, in words (the intro mail, NOTES, docs)
M.HOW = { stone = "from the start", wood = "from the start", sand = "the Pyrite Ore Hall badge", steel = "the rail yard (steel) badge",
  bronze = "the rail yard (steel) badge", obsidian = "the Ember Station badge or the volcano's legendary", ice = "the ice house badge",
  alloy = "clearing the Cipher lab under the mine (I3)", crystal = "the I9 mine's heart", marble = "the ORRE LEAGUE's first hall",
  gold = "becoming CHAMPION" }

-- pure (tests): does `rule` hold? ctx = { quest = fn(id) -> state, flag = fn(key) -> bool }
function M.test(rule, ctx)
  if rule == nil then return false end
  if rule.start then return true end
  if rule.any then for _, r in ipairs(rule.any) do if M.test(r, ctx) then return true end end return false end
  if rule.all then for _, r in ipairs(rule.all) do if not M.test(r, ctx) then return false end end return true end
  if rule.quest then return (ctx and ctx.quest and ctx.quest(rule.quest)) == "done" end
  if rule.flag then return (ctx and ctx.flag and ctx.flag(rule.flag)) == true end
  return false
end
function M.open(fam, ctx) return M.test(M.UNLOCK[fam], ctx) end

local function session() local B = package.loaded["src.colosseum.plus.PlusBoot"]; return B and B.active end
function M.ctxOf(store)
  if not (store and store.doc) then return nil end
  return { quest = function(id) return store:quest(id) end, flag = function(k) local ok, v = pcall(store.flag, store, k); return ok and v or false end }
end
-- the live game's answer (no C+ session: everything open - pure callers, the workbench previews)
function M.familyOpen(fam)
  local s = session()
  local ctx = s and M.ctxOf(s.store)
  if not ctx then return true end
  return M.open(fam, ctx)
end

-- the recipes / kits of a locked family are hidden in every outpost menu tab (OutpostB13's filter)
function M.hookB13()
  local okB, B13 = pcall(require, "src.colosseum.plus.outpost.OutpostB13")
  if not (okB and type(B13) == "table") or B13._cpstat2 then return end
  B13._cpstat2 = true
  local h0 = B13.hiddenId
  B13.hiddenId = function(f, id, ...)
    local D = package.loaded["src.colosseum.plus.outpost.OutpostData"]
    local bd = D and type(D) == "table" and D.BUILD and id and D.BUILD[id]
    if bd and bd.statue and not M.familyOpen(bd.fam) then M.stats.hidden = M.stats.hidden + 1; return true end
    return h0(f, id, ...)
  end
end

-- ---- the mails (PlusMail's "-- cpstat2" lines) -------------------------------------------------------------------------------
M.MAIL_Q = { id = "cpstat1" }
M.MAIL_FROM = "ORRE OUTPOST BOARD"
local function hasBase(store)
  local o = store and store.doc and store.doc.outpost
  return type(o) == "table" and type(o.bases) == "table" and next(o.bases) ~= nil
end
local function mailKey(id) return "plus.mail_cpstat2_" .. id end
-- the mails due now: none before the player owns an outpost; then the intro (every style open at that moment counts as
-- announced); afterwards one mail per newly opened family
function M.dueMails(s, f)
  local store = s and s.store
  if not (store and hasBase(store)) then return {} end
  local ctx = M.ctxOf(store)
  if not store:var(mailKey("0intro")) then
    for _, fam in ipairs(M.FAMILIES) do if M.open(fam, ctx) then store:setVar(mailKey(fam), true) end end
    return { { ref = "cpstat2.0intro", key = mailKey("0intro") } }
  end
  local out = {}
  for _, fam in ipairs(M.FAMILIES) do
    if not store:var(mailKey(fam)) and M.open(fam, ctx) then out[#out + 1] = { ref = "cpstat2." .. fam, key = mailKey(fam) } end
  end
  return out
end

local function line(key, subs)
  local s
  pcall(function() local ss = session(); s = require("src.colosseum.plus.PlusContent").text(ss.watcher.content, "cpstat1", key, "en") end)
  if type(s) == "table" then s = table.concat(s, " ") end
  s = s or ""
  for k, v in pairs(subs or {}) do s = s:gsub("{" .. k .. "}", (tostring(v):gsub("%%", "%%%%"))) end
  return s
end
M.line = line

-- the mail record of "cpstat2.<id>" (literal subject / sender / body, as PlusMail.text reads them)
function M.mailRecord(id)
  if id == "0intro" then
    local s = session()
    local ctx = s and M.ctxOf(s.store)
    local open, later = {}, {}
    for _, fam in ipairs(M.FAMILIES) do
      if not ctx or M.open(fam, ctx) then open[#open + 1] = M.NAME[fam] else later[#later + 1] = M.NAME[fam] .. " (" .. M.HOW[fam] .. ")" end
    end
    local body = { "Your outpost can show off your POKeMON now: statue pedestals are on the WORKBENCH's DECOR list.",
      "Place one, then pick any POKeMON you have caught to stand on top. Purified POKeMON can stand with a violet rim.",
      "Open now: " .. table.concat(open, ", ") .. "." }
    if #later > 0 then body[#body + 1] = "More styles open as you travel: " .. table.concat(later, ", ") .. "." end
    return { id = id, subjectLit = "OUTPOST DECOR: STATUES", fromLit = M.MAIL_FROM, bodyLit = body }
  end
  if M.UNLOCK[id] then
    local body = line("unlock_mail", { fam = M.NAME[id] })
    if body == "" then body = "OUTPOST DECOR: a new statue pedestal style is unlocked - " .. M.NAME[id] .. "." end
    return { id = id, subjectLit = "NEW PEDESTAL: " .. M.NAME[id], fromLit = M.MAIL_FROM, bodyLit = { body, "Unlocked by " .. M.HOW[id] .. "." } }
  end
  return nil
end

-- ---- the species the player may raise (caught / purified) ----------------------------------------------------------------
local natOf -- [disc index] = national dex (dex_plan: Hoenn 277..411 are indexed)
function M.dexOf(index)
  index = tonumber(index)
  if not index then return nil end
  if not natOf then
    natOf = {}
    local ok, plan = pcall(require, "src.colosseum.plus.data.encounters.dex_plan")
    for dex, s in pairs(ok and type(plan) == "table" and plan.species or {}) do if type(s) == "table" and s.index then natOf[s.index] = dex end end
  end
  return natOf[index] or (index <= 251 and index) or index
end

local function members(f)
  local out = {}
  local shop = f and f.scripts and f.scripts.shop
  local st = shop and shop.st
  for _, m in ipairs(st and st.party or {}) do out[#out + 1] = m end
  pcall(function() for _, box in ipairs(require("src.colosseum.field.Pc33").boxes(st)) do for _, m in pairs(box) do if type(m) == "table" then out[#out + 1] = m end end end end)
  return out, st
end
-- pure core (tests): caught = { [index] = true }, mems = { { species, purified, egg } } -> sorted list { { sp, purified } }
function M.pickList(caught, mems)
  local have, pur = {}, {}
  for sp, v in pairs(caught or {}) do if v and tonumber(sp) and tonumber(sp) > 0 then have[tonumber(sp)] = true end end
  for _, m in ipairs(mems or {}) do
    local sp = tonumber(m.species)
    if sp and sp > 0 and not m.egg then have[sp] = true; if m.purified then pur[sp] = true end end
  end
  local out = {}
  for sp in pairs(have) do out[#out + 1] = { sp = sp, purified = pur[sp] or false } end
  table.sort(out, function(a, b) local da, db = M.dexOf(a.sp) or a.sp, M.dexOf(b.sp) or b.sp; if da ~= db then return da < db end return a.sp < b.sp end)
  return out
end
function M.species(f)
  local caught = {}
  pcall(function() caught = require("src.colosseum.field.Memo2").load().caught or {} end)
  return M.pickList(caught, (members(f)))
end
function M.nameOf(f, sp)
  local nm
  pcall(function() local Mm = require("src.colosseum.field.Memo2"); local d = Mm.data(f); if d then nm = Mm.name(d, sp) end end)
  return nm or ("#" .. tostring(sp))
end

-- ---- the statue on a pedestal (own base: Outpost.spawnPiece; a visited base: OutpostVisit) ------------------------------------
local function drop(st, a)
  if not (st and st.decor and a) then return end
  for i = #st.decor, 1, -1 do if st.decor[i] == a then table.remove(st.decor, i) end end
end
-- the statue actor for pedestal actor `a` of piece p (build bd) -> actor | nil (no model in this cache: the pedestal alone)
function M.statueFor(st, f, a, p, bd)
  if not (a and p and bd and bd.statue and tonumber(p.sp)) then return nil end
  local S = require("src.colosseum.plus.outpost.OutpostState")
  local SF = require("src.colosseum.plus.statue.StatueField")
  local T = S.T(p)
  local sy = T.sy or 1
  local sxz = math.min(T.sx or 1, T.sz or 1)
  local fdeg = (st and st.frame and st.frame.facingToWorld) and st.frame:facingToWorld(T.ry or 0) or (a.facing or 0)
  local s = { species = tonumber(p.sp), isIndex = true, fam = bd.fam, shape = bd.shape, x = a.x, z = a.z, f = fdeg, h = SF.H * sy, shadow = p.sh and true or nil, scale = sxz }
  local sa = SF.make(f, s, (a.y or 0) + (bd.top or 18) * sy, (bd.half or 10.5) * sxz)
  if not sa then M.stats.missing = M.stats.missing + 1; return nil end
  sa.noMerge, sa.outpost, sa.lodKeep, sa.drawFar, sa.cpDecor = true, true, true, 2600, true
  if st and st.decor then st.decor[#st.decor + 1] = sa end
  M.stats.attached = M.stats.attached + 1
  return sa
end

-- (re)build a placed piece's statue: rec = Outpost's piece record { p, bd, actor }
function M.attach(st, f, rec)
  if not (rec and rec.bd and rec.bd.statue) then return nil end
  if rec.statue then drop(st, rec.statue); rec.statue = nil end
  local sa = M.statueFor(st, f, rec.actor, rec.p, rec.bd)
  if sa then
    local d0 = sa.draw
    sa.draw = function(self, ...) if rec.cut then return 0 end return d0(self, ...) end -- (the editor's level cut hides it with its pedestal)
    rec.statue = sa
  end
  return sa
end

-- ---- choosing the POKeMON (the OUTPOST menu's "statue" panel) ------------------------------------------------------------
local function OP() return require("src.colosseum.plus.outpost.Outpost") end
local function sound(f, id) pcall(function() require("src.colosseum.ColosseumAudio").play(id, f and f.cache) end) end

function M.plaque(f, p, bd)
  local fam = M.NAME[bd.fam] or tostring(bd.fam)
  if not tonumber(p.sp) then return line("decor_empty", { fam = fam:lower() }) end
  local owner = "your"
  pcall(function() owner = require("src.colosseum.field.FieldNames").get(f).player .. "'s" end)
  local mon = M.nameOf(f, p.sp) .. (p.sh and " (PURIFIED)" or "")
  local s = line("decor_plaque", { mon = mon, fam = fam:lower(), owner = owner })
  s = s:gsub("'s's", "'s"):gsub("your's", "your")
  return s
end

function M.setSpecies(f, rec, sp, sh)
  rec.p.sp = sp and tonumber(sp) or nil
  rec.p.sh = (sp and sh) and true or nil
  M.stats.picks = M.stats.picks + 1
  pcall(function() OP().store().dirty = true end)
  return M.attach(OP().st, f, rec)
end

-- the panel's rows (OutpostMenu.rows' "-- cpstat2" line)
function M.panelRows(f, m, o)
  local rec = OP().pieces[m.panel.n]
  if not (rec and rec.bd and rec.bd.statue) then m.panel = nil; return nil end
  local p, bd = rec.p, rec.bd
  m.title = bd.name
  local rows = {}
  rows[#rows + 1] = { text = M.plaque(f, p, bd), right = "", on = false, desc = line("decor_pick_mon") }
  for _, e in ipairs(M.species(f)) do
    local nm = M.nameOf(f, e.sp)
    local cur = tonumber(p.sp) == e.sp and not p.sh
    rows[#rows + 1] = { text = nm, right = cur and "ON THE PEDESTAL" or "", on = true, statueSp = e.sp,
      act = function() M.setSpecies(f, rec, e.sp, false); sound(f, 0x3CA) end }
    if e.purified then
      local curP = tonumber(p.sp) == e.sp and p.sh
      rows[#rows + 1] = { text = nm .. " (PURIFIED)", right = curP and "ON THE PEDESTAL" or "violet rim", on = true, statueSp = e.sp, statueSh = true,
        act = function() M.setSpecies(f, rec, e.sp, true); sound(f, 0x3CA) end }
    end
  end
  if #rows == 1 then rows[#rows + 1] = { text = "(catch a POKeMON first - it can stand here then)", on = false } end
  rows[#rows + 1] = { text = "EMPTY PEDESTAL", right = tonumber(p.sp) and "take it down" or "", on = tonumber(p.sp) ~= nil,
    act = function() M.setSpecies(f, rec, nil); sound(f, 0x44) end }
  return rows
end

-- A on a placed pedestal (Outpost.act's "-- cpstat2" line)
function M.act(f, rec)
  require("src.colosseum.plus.outpost.OutpostMenu").open(f, { panel = "statue", n = rec.p.n })
  return true
end

-- just placed from the BUILD tab (OutpostPlace's "-- cpstat2" line): the lead POKeMON (else the first caught) stands on it,
-- then the choice opens
function M.placed(f, p, rec)
  if not rec then return end
  local list = M.species(f)
  local lead
  pcall(function() lead = f.scripts.shop.st.party[1].species end)
  local pick
  for _, e in ipairs(list) do if e.sp == lead then pick = e.sp end end
  pick = pick or (list[1] and list[1].sp)
  if pick then M.setSpecies(f, rec, pick, false) end
  M.act(f, rec)
end

return M
