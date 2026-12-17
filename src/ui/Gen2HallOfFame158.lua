-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Cartridge-derived data is excluded and is not the
-- copyright holder's to license.

-- THE GEN 2 HALL OF FAME ON THE CARTRIDGE'S OWN TIMELINE (round 158).
--
-- field.gen2RomTables.hof158 (src/import/Gen2Screens158.lua) is the
-- cartridge's HallOfFame run frame by frame on an invented one-mon party:
-- the BG map states, scroll and palettes per frame, where it placed the pics,
-- where it printed what, the frames it waited for a button on, and PROF.OAK's
-- rating lines by count.  This plays it for the real party: the frames before
-- the first mon (the music fading, SAVING RECORD...), the one-mon stretch once
-- per mon of the party, then the player's stretch; the pics are the app's
-- sprites at the cartridge's cells (scrolled the way the BG scrolls: the back
-- pic and the front pic slide in), the printed values are the party's, a
-- button wait holds until A / B, and the rating is the line for the player's
-- own count.  hofPC158 (the PC's HALL OF FAME row) plays the same way per
-- recorded team.  Nothing in this file holds cartridge data.
local Ppu = require("src.render.Gen2Ppu156")
local Font = require("src.render.Font")
local tableOf = Ppu.tableOf

local M = {}
M.__index = M
M.isOpaque = true

function M.tables(game, name)
  local okV, GV = pcall(require, "src.core.GameVersion")
  if not (okV and GV.isGen2 and GV.isGen2()) then return nil end
  local d = game and game.data
  local R = d and d.field and d.field.gen2RomTables
  local T = R and R[name or "hof158"]
  if type(T) ~= "table" or T.error or type(T.states) ~= "table" or type(T.timeline) ~= "table" then return nil end
  return T
end

local function list(t)
  local o = {}
  for i = 1, 100000 do local v = tableOf(t, i) if v == nil then break end o[#o + 1] = v end
  return o
end
M._list = list

-- the states as whole BG maps (cell 0-1023 -> tile * 256 + attr) and the
-- tile key -> pool index each one needs
local decoded = setmetatable({}, { __mode = "k" })
local function decode(T)
  if decoded[T] then return decoded[T] end
  local out = {}
  local cur = {}
  for i = 0, 1023 do cur[i] = 0x7F * 256 end
  for k, st in ipairs(list(T.states)) do
    local d = tostring(st.d or "")
    for i = 1, #d - 6, 7 do
      local cell = tonumber(d:sub(i, i + 2), 16)
      local t, a = tonumber(d:sub(i + 3, i + 4), 16), tonumber(d:sub(i + 5, i + 6), 16)
      if cell then cur[cell] = t * 256 + a end
    end
    local cells = {}
    for i = 0, 1023 do cells[i] = cur[i] end
    local tk = {}
    local th = tostring(st.t or "")
    for i = 1, #th - 6, 7 do
      local key, idx = tonumber(th:sub(i, i + 2), 16), tonumber(th:sub(i + 3, i + 6), 16)
      if key then tk[key] = idx end
    end
    out[k] = { cells = cells, tiles = tk }
  end
  -- per template frame: state, scroll, palette
  local fr = {}
  local f = 0
  for _, run in ipairs(list(T.timeline)) do
    for _ = 1, tonumber(run.n) or 1 do
      f = f + 1
      fr[f] = { state = tonumber(run.state) or 1, scx = tonumber(run.scx) or 0, scy = tonumber(run.scy) or 0,
        pal = tonumber(run.pal) or 1 }
    end
  end
  local D = { states = out, frames = fr, n = f, pals = list(T.pals), pool = T.pool,
    pics = list(T.pics), fields = list(T.fields), waits = {} }
  for _, w in ipairs(list(T.waits)) do D.waits[tonumber(w)] = true end
  -- each pic's steady palette set: the one it is up in longest (a fade is
  -- read against it)
  for _, p in ipairs(D.pics) do
    local n, best, bestN = {}, nil, -1
    for f = math.max(1, tonumber(p.from) or 1), math.min(D.n, tonumber(p.to) or D.n) do
      local pi = fr[f] and fr[f].pal
      if pi then n[pi] = (n[pi] or 0) + 1 if n[pi] > bestN then best, bestN = pi, n[pi] end end
    end
    p.steady = best
  end
  decoded[T] = D
  return D
end
M._decode = decode

local GREY = { { 1, 1, 1 }, { 0.66, 0.66, 0.66 }, { 0.33, 0.33, 0.33 }, { 0, 0, 0 } }

-- palette set -> 32 colours (0-1); "" = never written by the run
local function palette(h)
  local cols = {}
  for i = 1, 32 do
    local s = type(h) == "string" and h:sub(i * 6 - 5, i * 6) or ""
    if #s == 6 then
      cols[i] = { tonumber(s:sub(1, 2), 16) / 255, tonumber(s:sub(3, 4), 16) / 255, tonumber(s:sub(5, 6), 16) / 255 }
    else
      cols[i] = GREY[(i - 1) % 4 + 1]
    end
  end
  return cols
end

-- one palette set's first palette is one colour: the screen is blanked
local function blank(cols)
  local a = cols[1]
  for i = 2, 4 do
    local b = cols[i]
    if math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) + math.abs(a[3] - b[3]) > 0.01 then return false end
  end
  return true
end

-- the template frames of the sequence: before the first mon, one stretch per
-- mon (mon index attached), the player's
local function schedule(T, D, nMons)
  local monAt, playerAt = tonumber(T.monAt), tonumber(T.playerAt)
  local s = {}
  if not (monAt and playerAt) then
    for f = 1, D.n do s[#s + 1] = { tf = f } end
    return s
  end
  for f = 1, monAt - 1 do s[#s + 1] = { tf = f } end
  for i = 1, math.max(1, nMons) do
    for f = monAt, playerAt - 1 do s[#s + 1] = { tf = f, mon = i } end
  end
  for f = playerAt, D.n do s[#s + 1] = { tf = f } end
  return s
end

-- what the induction shows for the party: the save's last team
local function team(game)
  local hof = game.save and game.save.hallOfFame
  local last = type(hof) == "table" and hof[#hof] or nil
  if type(last) == "table" and #last > 0 then return last end
  local o = {}
  for i, m in ipairs(game.save and game.save.party or {}) do
    o[i] = { species = m.species, level = m.level, nickname = m.nickname, otId = m.otId, dvs = m.dvs, gender = m.gender }
  end
  return o
end

function M.new(game, onDone, mode)
  local name = mode == "pc" and "hofPC158" or "hof158"
  local T = M.tables(game, name)
  if not T then return nil end
  local self = setmetatable({}, M)
  self.game, self.onDone, self.T = game, onDone, T
  self.D = decode(T)
  if mode == "pc" then
    -- the PC: every recorded team, the latest first, one mon a screen
    self.pcMode = true
    self.mons = {}
    self.sched = {}
    local hof = type(game.save and game.save.hallOfFame) == "table" and game.save.hallOfFame or {}
    local hold = tonumber(T.holdAt) or self.D.n
    for t = #hof, 1, -1 do
      for _, m in ipairs(type(hof[t]) == "table" and hof[t] or {}) do
        self.mons[#self.mons + 1] = m
        for f = 1, hold do self.sched[#self.sched + 1] = { tf = f, mon = #self.mons, famer = t, hold = f == hold } end
      end
    end
  else
    self.mons = team(game)
    self.sched = schedule(T, self.D, #self.mons)
  end
  self.i = 1
  self.h158 = { seg = "pre" }
  self.sprites = {}
  return self
end

function M:enter() end

local function seconds(save)
  local ok, v = pcall(function() return require("src.core.SaveData").playSeconds(save) end)
  if ok and tonumber(v) then return tonumber(v) end
  return tonumber(save and save.playTime) or 0
end

local function counts(save)
  local seen, owned = 0, 0
  local dex = save and save.pokedex or {}
  for _ in pairs(dex.seen or {}) do seen = seen + 1 end
  for _ in pairs(dex.owned or {}) do owned = owned + 1 end
  return seen, owned
end

-- PrintNum: `digits` cells, leading zeros or right-aligned, or left-aligned
local function num(v, fd)
  local d = tonumber(fd.digits) or 3
  local s = tostring(math.max(0, math.floor(tonumber(v) or 0)))
  if #s > d then s = s:sub(-d) end
  if fd.zeros then s = string.rep("0", d - #s) .. s
  elseif not fd.left then s = string.rep(" ", d - #s) .. s end
  return s
end

function M:value(fd, mon)
  local game = self.game
  local data, save = game.data, game.save
  local def = mon and data.pokemon and data.pokemon[mon.species]
  local k = fd.kind
  if k == "dexno" then return num(def and tonumber(def.index) or 0, fd)
  elseif k == "species" then return def and tostring(def.name or ""):upper() or ""
  elseif k == "nick" then return tostring(mon and mon.nickname or (def and def.name) or "")
  elseif k == "level" then return num(mon and mon.level or 0, fd)
  elseif k == "id" then return num(mon and mon.otId or (save.player and save.player.id) or 0, fd)
  elseif k == "player" then return tostring(save.player and save.player.name or "")
  elseif k == "playerId" then return num(save.player and save.player.id or 0, fd)
  elseif k == "hours" then return num(math.floor(seconds(save) / 3600), fd)
  elseif k == "minutes" then return num(math.floor(seconds(save) / 60) % 60, fd)
  elseif k == "seen" then local s = counts(save) return num(s, fd)
  elseif k == "owned" then local _, o = counts(save) return num(o, fd)
  elseif k == "famer" then return num(self.sched[math.min(self.i, #self.sched)].famer or 1, fd)
  end
  return ""
end

-- the mon's gender, if any (the cartridge prints the symbol from the DVs)
local function genderOf(game, mon)
  if not mon then return nil end
  if mon.gender == "male" or mon.gender == "female" then return mon.gender end
  local ok, g = pcall(function() return require("src.pokemon.Pokemon").genderOf(game.data, mon) end)
  if ok and (g == "male" or g == "female") then return g end
  return nil
end

function M:rating()
  local _, owned = counts(self.game.save)
  local best
  for _, r in ipairs(list(self.T.ratings)) do
    if owned >= (tonumber(r.from) or 0) then best = r.text end
  end
  return best
end

function M:update()
  local input = self.game.input
  local s = self.sched[self.i]
  if not s then
    self.game.stack:pop()
    if self.onDone then self.onDone() end
    return
  end
  local tf = s.tf
  if self.pcMode then
    -- _HallOfFamePC's own joypad loop: A the next mon, B out
    self.h158.seg = "pc" .. tostring(s.mon)
    if s.hold then
      if input:wasPressed("b") then self.i = #self.sched + 1
      elseif input:wasPressed("a") then self.i = self.i + 1 end
      return
    end
    self.i = self.i + 1
    return
  end
  self.h158.seg = s.mon and ("mon" .. s.mon) or (tf < (tonumber(self.T.monAt) or 0) and "pre" or "player")
  -- sound at the cartridge's frames: the music, each mon's cry (its info box)
  if tf == tonumber(self.T.musicAt) and not s.played then
    s.played = true
    pcall(require("src.core.Music").play, self.game.data, "Music_HallOfFame")
  end
  for _, fd in ipairs(self.D.fields) do
    if fd.kind == "dexno" and tf == tonumber(fd.from) and s.mon and not s.cried then
      s.cried = true
      local mon = self.mons[s.mon]
      if mon then pcall(require("src.core.Sound").playCry, self.game.data, mon.species) end
    end
  end
  -- PROF.OAK's rating: the line for the player's count, in the text box
  local ra, rr = tonumber(self.T.ratingAt), tonumber(self.T.ratingResume)
  if ra and rr and tf == ra and not self.rated then
    local line = self:rating()
    if line then
      self.rated = true
      self.ratingLine = line
      local TextBox = require("src.render.TextBox")
      self.game.stack:push(TextBox.new(self.game, line, function()
        -- the cartridge's JoyWaitAorB after the line: the press goes on past it
        for j = self.i, #self.sched do
          if self.sched[j].tf >= rr then self.i = j break end
        end
      end))
      return
    end
  end
  -- a button wait holds here until A / B (the cartridge's press came 8 frames
  -- in: the frames after it follow)
  if self.D.waits[tf] then
    if input:wasPressed("a") or input:wasPressed("b") then
      for j = self.i, #self.sched do
        if self.sched[j].tf >= tf + 9 then self.i = j return end
      end
      self.i = #self.sched + 1
    end
    return
  end
  self.i = self.i + 1
end

function M:sprite(key, path)
  local c = self.sprites[key]
  if c == nil then
    local ok, img = pcall(love.graphics.newImage, path and require("src.render.Assets").resolve(path) or "")
    c = ok and img or false
    if c then c:setFilter("nearest", "nearest") end
    self.sprites[key] = c
  end
  return c or nil
end

-- a four-shade (Game Boy) pic in the mon's own colours: its shades ranked
-- light to dark onto the palette's four (as round 157's evolution does)
local function recolor(path, palHex)
  local ok, data = pcall(love.image.newImageData, require("src.render.Assets").resolve(path))
  if not ok or not data then return nil end
  local cols, seen = {}, {}
  data:mapPixel(function(_, _, r, g, b, a)
    if a > 0.5 then
      local k = string.format("%d,%d,%d", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
      if not seen[k] then seen[k] = true cols[#cols + 1] = { k, 0.3 * r + 0.59 * g + 0.11 * b } end
    end
    return r, g, b, a
  end)
  table.sort(cols, function(a, b) return a[2] > b[2] end)
  local rank = {}
  for i, c in ipairs(cols) do rank[c[1]] = math.min(4, math.floor((i - 1) * 4 / math.max(1, #cols)) + 1) end
  if #cols <= 4 then for i, c in ipairs(cols) do rank[c[1]] = i + (4 - #cols) end end
  local pal = {}
  for i = 0, 3 do
    local h = palHex:sub(i * 6 + 1, i * 6 + 6)
    pal[i + 1] = { (tonumber(h:sub(1, 2), 16) or 0) / 255, (tonumber(h:sub(3, 4), 16) or 0) / 255, (tonumber(h:sub(5, 6), 16) or 0) / 255 }
  end
  data:mapPixel(function(_, _, r, g, b, a)
    if a <= 0.5 then return r, g, b, a end
    local k = string.format("%d,%d,%d", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
    local c = pal[rank[k] or 4]
    return c[1], c[2], c[3], a
  end)
  local img = love.graphics.newImage(data)
  img:setFilter("nearest", "nearest")
  return img
end

-- a fade step read against the steady palette: per shade, which steady
-- shade it shows (nil: a colour of its own)
local function fadeMap(cur, steady)
  local m, same = {}, true
  for i = 1, 4 do
    local c = cur[i]
    for j = 1, 4 do
      local s = steady[j]
      if math.abs(c[1] - s[1]) + math.abs(c[2] - s[2]) + math.abs(c[3] - s[3]) < 0.02 then m[i] = j break end
    end
    if m[i] ~= i then same = false end
  end
  return m, same
end

local function hexOf(c)
  return string.format("%02x%02x%02x", math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5))
end

-- the app's palette for the mon, as "rrggbb" x 4
local function monHex(game, mon)
  local PFX = require("src.render.PaletteFX")
  local okS, shiny = pcall(function() return require("src.pokemon.Pokemon").isShiny(mon) end)
  local okP, mp = pcall(PFX.monPal, game.data, mon.species, false, okS and shiny or false, mon)
  if not (okP and type(mp) == "table") then return nil end
  local o = {}
  for i = 1, 4 do
    local c = mp[i] or {}
    local r, g, b = tonumber(c[1] or c.r) or 0, tonumber(c[2] or c.g) or 0, tonumber(c[3] or c.b) or 0
    if r <= 1 and g <= 1 and b <= 1 then r, g, b = r * 255, g * 255, b * 255 end
    o[i] = string.format("%02x%02x%02x", math.floor(r + 0.5), math.floor(g + 0.5), math.floor(b + 0.5))
  end
  return table.concat(o)
end

function M:picImage(p, mon, cols)
  local Sprites = require("src.pokemon.Sprites")
  local data = self.game.data
  -- during a palette fade: the pic's own shades moved the way the
  -- cartridge's palette moved
  local steady = p.steady and palette(self.D.pals[p.steady])
  if cols and steady then
    local m, same = fadeMap(cols, steady)
    if not same then
      local base
      if p.who == "player" then base = steady
      elseif mon then
        local h = monHex(self.game, mon)
        if h then
          base = {}
          for i = 0, 3 do base[i + 1] = { tonumber(h:sub(i * 6 + 1, i * 6 + 2), 16) / 255, tonumber(h:sub(i * 6 + 3, i * 6 + 4), 16) / 255, tonumber(h:sub(i * 6 + 5, i * 6 + 6), 16) / 255 } end
        end
      end
      if base then
        local hx = {}
        for i = 1, 4 do hx[i] = hexOf(m[i] and base[m[i]] or cols[i]) end
        local hex = table.concat(hx)
        local key = (p.who == "player" and "player" or tostring(mon and mon.species)) .. ":" .. p.side .. ":" .. hex
        local c = self.sprites[key]
        if c == nil then
          local okP, path
          if p.who == "player" then okP, path = pcall(Sprites.playerPath, data, p.side, { kind = "hof" })
          else okP, path = pcall(Sprites.path, data, mon.species, p.side, { mon = mon }) end
          c = okP and path and recolor(path, hex) or false
          self.sprites[key] = c
        end
        if c then return c end
      end
    end
  end
  if p.who == "player" then
    local ok, path = pcall(Sprites.playerPath, data, p.side, { kind = "hof" })
    local key = "player:" .. p.side
    if self.sprites[key] == nil and ok and path and steady then
      -- a four-shade pic (Gold / Silver's) takes the cartridge's own palette
      -- for it; a coloured one is drawn as it is
      local okD, d = pcall(love.image.newImageData, require("src.render.Assets").resolve(path))
      local grey = okD and d and true or false
      if grey then
        d:mapPixel(function(_, _, r, g, b, a)
          if a > 0.5 and (math.abs(r - g) > 0.02 or math.abs(g - b) > 0.02) then grey = false end
          return r, g, b, a
        end)
      end
      if grey then
        local hx = {}
        for i = 1, 4 do hx[i] = hexOf(steady[i]) end
        self.sprites[key] = recolor(path, table.concat(hx)) or false
      end
    end
    return self:sprite(key, ok and path or nil)
  end
  if not mon then return nil end
  local key = tostring(mon.species) .. ":" .. p.side
  local c = self.sprites[key]
  if c ~= nil then return c or nil end
  local ok, path, trueColor = pcall(Sprites.path, data, mon.species, p.side, { mon = mon })
  local img
  if ok and path and not trueColor then
    local hex = monHex(self.game, mon)
    if hex then img = recolor(path, hex) end
  end
  if img then self.sprites[key] = img return img end
  return self:sprite(key, ok and path or nil)
end

-- the BG map of a state in a palette set, 256 x 256
function M:mapImage(si, pi)
  local D = self.D
  return Ppu.image(self, si .. ":" .. pi, function()
    local st = D.states[si]
    if not st then return nil end
    local cols = palette(D.pals[pi])
    local img = love.image.newImageData(256, 256)
    for cell = 0, 1023 do
      local code = st.cells[cell] or 0x7F00
      local t, a = math.floor(code / 256), code % 256
      local key = (math.floor(a / 8) % 2 == 1 and 256 or 0) + t
      local idx = st.tiles[key]
      local px = idx and Ppu.pixelsOf(tableOf(D.pool, idx))
      local x0, y0 = (cell % 32) * 8, math.floor(cell / 32) * 8
      local p0 = (a % 8) * 4
      for y = 0, 7 do
        for x = 0, 7 do
          local tx, ty = x, y
          if math.floor(a / 32) % 2 == 1 then tx = 7 - x end
          if math.floor(a / 64) % 2 == 1 then ty = 7 - y end
          local c = px and px[ty * 8 + tx + 1] or 0
          local col = cols[p0 + c + 1]
          img:setPixel(x0 + x, y0 + y, col[1], col[2], col[3], 1)
        end
      end
    end
    return img
  end)
end

local function wrapped(v, size)
  v = v % 256
  if v > 256 - size then v = v - 256 end
  return v
end

function M:draw()
  local s = self.sched[math.min(self.i, #self.sched)]
  if not s then return end
  local tf = s.tf
  -- (held on a pushed rating box: the frame before it)
  local D = self.D
  local F = D.frames[tf] or D.frames[D.n]
  if not F then return end
  local cols = palette(D.pals[F.pal])
  local img = self:mapImage(F.state, F.pal)
  love.graphics.setColor(1, 1, 1, 1)
  if img then
    -- the BG wraps: the map and its copies right / below
    love.graphics.draw(img, -F.scx, -F.scy)
    love.graphics.draw(img, -F.scx + 256, -F.scy)
    love.graphics.draw(img, -F.scx, -F.scy + 256)
    love.graphics.draw(img, -F.scx + 256, -F.scy + 256)
  end
  local mon = s.mon and self.mons[s.mon] or nil
  -- the pics, where the cartridge placed its own (blank palettes: hidden)
  if not blank(cols) then
    for _, p in ipairs(D.pics) do
      if tf >= tonumber(p.from) and tf <= tonumber(p.to) then
        local pimg = self:picImage(p, mon, cols)
        if pimg then
          local w, h = (tonumber(p.w) or 7) * 8, (tonumber(p.h) or 7) * 8
          local iw, ih = pimg:getWidth(), pimg:getHeight()
          local sc = math.min(1, w / iw, h / ih)
          local cell = tonumber(p.cell) or 0
          local bx, by = (cell % 20) * 8, math.floor(cell / 20) * 8
          local x = wrapped(bx - F.scx, w) + math.floor((w - iw * sc) / 2)
          local y = wrapped(by - F.scy, h) + (h - ih * sc)
          love.graphics.setColor(1, 1, 1, 1)
          love.graphics.draw(pimg, x, y, 0, sc, sc)
        end
      end
    end
  end
  -- the printed values, in the ink the palette gives the text now (a fade
  -- takes them with it)
  local ink = cols[4]
  local function inked() Font.beginTint() love.graphics.setColor(ink[1], ink[2], ink[3], 1) end
  local function uninked() Font.endTint() love.graphics.setColor(1, 1, 1, 1) end
  for _, fd in ipairs(D.fields) do
    if tf >= tonumber(fd.from) and tf <= tonumber(fd.to) then
      local v = self:value(fd, mon)
      local cell = tonumber(fd.cell) or 0
      local x, y = wrapped((cell % 20) * 8 - F.scx, 8), wrapped(math.floor(cell / 20) * 8 - F.scy, 8)
      if fd.tail and img then
        -- the rest of the line moves with the number (the cartridge's
        -- invented one was lenA long)
        local lenA = tonumber(fd.lenA) or 1
        local c0 = cell % 20 + lenA
        local shift = #v - lenA
        local bg = cols[1]
        love.graphics.setColor(bg[1], bg[2], bg[3], 1)
        love.graphics.rectangle("fill", x + lenA * 8, y, math.max(0, (19 - c0) * 8), 8)
        love.graphics.setColor(1, 1, 1, 1)
        self.quads = self.quads or {}
        for col = c0, 18 - math.max(0, shift) do
          local q = self.quads[col * 32 + math.floor(cell / 20)]
          if not q then
            q = love.graphics.newQuad(col * 8, math.floor(cell / 20) * 8, 8, 8, 256, 256)
            self.quads[col * 32 + math.floor(cell / 20)] = q
          end
          love.graphics.draw(img, q, x + (col - cell % 20 + shift) * 8, y)
        end
      end
      inked() Font.draw(v, x, y) uninked()
    end
  end
  love.graphics.setColor(1, 1, 1, 1)
  local g = self.T.gender
  if type(g) == "table" and mon and tf >= tonumber(g.from) and tf <= tonumber(g.to) then
    local which = genderOf(self.game, mon)
    local idx = which == "male" and tonumber(g.maleTile) or which == "female" and tonumber(g.femaleTile) or nil
    local px = idx and Ppu.pixelsOf(tableOf(D.pool, idx))
    if px then
      local cell = tonumber(g.cell)
      local x0, y0 = (cell % 20) * 8 - F.scx, math.floor(cell / 20) * 8 - F.scy
      for y = 0, 7 do
        for x = 0, 7 do
          local c = px[y * 8 + x + 1]
          if c ~= 0 then
            local col = cols[c + 1]
            love.graphics.setColor(col[1], col[2], col[3], 1)
            love.graphics.rectangle("fill", x0 + x, y0 + y, 1, 1)
          end
        end
      end
      love.graphics.setColor(1, 1, 1, 1)
    end
  end
  -- after the rating line: its last two rows stay in the box (the
  -- cartridge's own invented-count line is under them, blanked)
  local ra = tonumber(self.T.ratingAt)
  if ra and self.ratingLine and tf >= ra then
    local inner = cols[1]
    love.graphics.setColor(inner[1], inner[2], inner[3], 1)
    love.graphics.rectangle("fill", 8, 13 * 8, 144, 32)
    love.graphics.setColor(1, 1, 1, 1)
    local page = self.ratingLine:gsub("\r", "")
    page = page:match("[^\f]*$") or page
    local rows = {}
    for r in (page:gsub("\v", "\n") .. "\n"):gmatch("([^\n]*)\n") do rows[#rows + 1] = r end
    local a, b = rows[#rows - 1], rows[#rows]
    inked()
    if a then Font.draw(a, 8, 14 * 8) end
    if b then Font.draw(b, 8, 16 * 8) end
    uninked()
  end
end

return M
