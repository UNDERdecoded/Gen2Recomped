-- HAIR ON EVERY SHEET (look-fix round 1, user bug 2026-12-22: "changing the
-- hair colour doesn't always work").
--
-- AvatarParts finds a sheet's HAIR by its palette: the hand maps name the
-- protagonists' hair colours, the classifier takes the colours that sit (on
-- average) in the top HAIR_TOP of each figure.  Measured on Emerald's 141
-- MY LOOK sheets (scratch lookfix1 HAIRSCAN): on 32 of them no colour
-- qualifies -- the hair shares its colour with the shoes or the coat, so its
-- average sits lower -- and HAIR then changed nothing at all.  Same on any
-- back / front pic whose palette a hand map does not cover.
--
-- THE FALLBACK (only when HAIR is chosen and no colour of the sheet is HAIR):
-- the head band itself.  In each figure (cell) the opaque pixels in the top
-- HAIR_TOP share of the figure's height that are not skin, not an outline
-- (value under OUTLINE_V) and not a white highlight take the hair colour,
-- each keeping its own place in the ramp (AvatarParts.remap, as a palette
-- part would).  So a sheet with no separate hair slot still shows the chosen
-- hair (or hat) colour, and nothing below the head changes.
-- No game data in this file.

local Parts = require("src.online.world.AvatarParts")

local H = {}

H.OUTLINE_V = 0.24
H.WHITE_S, H.WHITE_V = 0.12, 0.8

-- does the sheet need the fallback?  entries = the sheet's colours,
-- map = colour -> part (AvatarParts.mapFor), parts = the chosen part values
function H.needed(entries, map, parts)
  if type(parts) ~= "table" or not parts.h or type(map) ~= "table" then return false end
  for _, e in ipairs(entries or {}) do
    local part = map[e.key]
    if part == "h" or (part and Parts.BAND[part] == "h") then return false end
  end
  return true
end

local function skinLike(r, g, b)
  local h, s, v = Parts.rgbToHsv(r, g, b)
  return h >= 8 and h <= 45 and s >= 0.12 and s <= 0.62 and v >= 0.5
end

-- is this colour a hair candidate (not skin, outline or white highlight)?
function H.candidate(r, g, b, part)
  if part == "s" or part == "ns" then return false end
  local _, s, v = Parts.rgbToHsv(r, g, b)
  if v < H.OUTLINE_V then return false end
  if s < H.WHITE_S and v > H.WHITE_V then return false end
  if not part and skinLike(r, g, b) then return false end
  return true
end

-- the head band of an ImageData: { [y * w + x] = true } for the pixels the
-- fallback paints, and the band's most saturated candidate (the ramp's top)
function H.mask(id, cellH, map)
  local w, h = id:getDimensions()
  cellH = math.max(1, math.floor(tonumber(cellH) or h))
  local tops, bots = {}, {}
  for y = 0, h - 1 do
    local f = math.floor(y / cellH)
    for x = 0, w - 1 do
      local _, _, _, a = id:getPixel(x, y)
      if a > 0 then
        if not tops[f] then tops[f] = y end
        bots[f] = y
        break
      end
    end
  end
  local accept, maxS, n, maxV = {}, 0, 0, 0
  for y = 0, h - 1 do
    local f = math.floor(y / cellH)
    local t0, b0 = tops[f], bots[f]
    if t0 then
      local fy = (y - t0) / math.max(1, b0 - t0 + 1)
      if fy < Parts.HAIR_TOP then
        for x = 0, w - 1 do
          local r, g, b, a = id:getPixel(x, y)
          if a > 0 and H.candidate(r, g, b, map and map[Parts.hexOf(r, g, b)]) then
            accept[y * w + x] = true
            n = n + 1
            local _, s, v = Parts.rgbToHsv(r, g, b)
            if s > maxS then maxS = s end
            if v > maxV then maxV = v end
          end
        end
      end
    end
  end
  return accept, maxS, n, maxV
end

-- the hair colour for one accepted pixel (a dark band lifted as a hair
-- ramp is: AvatarParts.hairLift)
function H.paint(r, g, b, p, maxS, maxV)
  return Parts.remap(r, g, b, p, maxS, Parts.hairLift(maxV, p))
end

return H
