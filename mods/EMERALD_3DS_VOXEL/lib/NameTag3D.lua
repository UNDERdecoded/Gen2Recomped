-- e3ds28: online players' name tags in the 3D view.  The base game draws a
-- ghost's tag in its own NPC draw (src/online/world/Presence.lua
-- drawOverhead: within Presence.NAME_RANGE cells of the player, a grey tag
-- while busy); the 3D view draws walkers as cards, so the tag never showed.
-- Here each ghost card near the player gets a small card of its tag over
-- the head, in the world's depth (a wall in front hides it), drawn with the
-- base game's own Presence.drawTag into a small canvas made once per name
-- (outside the 3D pass, a frame later than first asked).  No ghosts: one
-- pass over the cards and nothing else.  E3DS_TAGS28=0: off.

local NameTag = {}

local cache, want, order = {}, {}, {}
local MAX = 24

local function presence() return package.loaded["src.online.world.Presence"] end

local function keyOf(text, busy) return (busy and "1" or "0") .. text end

-- before the 3D pass: the canvases asked for last frame
function NameTag.prepare()
  if not next(want) then return end
  local P = presence()
  for k, w in pairs(want) do
    want[k] = nil
    if not cache[k] and P and P.drawTag and love.graphics.newCanvas then
      local okW, tw = pcall(function()
        local okF, Font = pcall(require, "src.render.Font")
        if okF and Font and Font.width then return Font.width(w.text) end
        return love.graphics.getFont():getWidth(w.text)
      end)
      local th = (P.tagHeight and select(2, pcall(P.tagHeight))) or 10
      tw = (okW and tonumber(tw)) or (#w.text * 6)
      th = tonumber(th) or 10
      local cw, ch = math.max(4, math.ceil(tw + 4)), math.max(4, math.ceil(th))
      local okC, canvas = pcall(love.graphics.newCanvas, cw, ch)
      if okC and canvas then
        canvas:setFilter("nearest", "nearest")
        love.graphics.push("all")
        love.graphics.setCanvas(canvas)
        love.graphics.clear(0, 0, 0, 0)
        love.graphics.origin()
        love.graphics.setShader()
        pcall(P.drawTag, w.text, cw / 2, ch, w.busy)
        love.graphics.pop()
        cache[k] = { img = canvas, w = cw, h = ch }
        order[#order + 1] = k
        if #order > MAX then
          local old = table.remove(order, 1)
          if cache[old] then pcall(cache[old].img.release, cache[old].img) end
          cache[old] = nil
        end
      end
    end
  end
end

-- the tag cards for this frame's ghost cards (empty without ghosts)
function NameTag.cards(cards, state)
  if os.getenv("E3DS_TAGS28") == "0" then return nil end
  local list
  for _, c in ipairs(cards) do
    local e = c.ent
    local pid = e and e.remotePlayer
    if pid then
      local P = presence()
      local ghost = P and P.ghosts and P.ghosts[pid]
      local member = ghost and ghost.member
      local p = state and state.player
      if member and p then
        local near = math.abs((p.cellX or 0) - (e.cellX or 0)) + math.abs((p.cellY or 0) - (e.cellY or 0))
                     <= (P.NAME_RANGE or 4)
        if near then
          local text = (member.name or "?") .. (member.v and "+" or "")
          local k = keyOf(text, member.busy)
          local t = cache[k]
          if not t then want[k] = { text = text, busy = member.busy and true or false }
          else
            local layY, layZ = c.layY or 1, c.layZ or 0
            local lift = c.height + 2 / 16                       -- (Presence: 4 px over a 16 px head; the card's own top)
            list = list or {}
            list[#list + 1] = {
              img = t.img, x = c.x, y = c.y + lift * layY, z = c.z + lift * layZ,
              halfW = t.w / 32, height = t.h / 16, u0 = 0, u1 = 1, v0 = 0, v1 = 1, layY = layY, layZ = layZ,
            }
          end
        end
      end
    end
  end
  return list
end

-- after the walkers: depth-tested, not written (a tag never hides a wall)
function NameTag.draw(sh, drawCard, list)
  if not list then return end
  love.graphics.setDepthMode("lequal", false)
  love.graphics.setBlendMode("alpha")
  for _, t in ipairs(list) do drawCard(sh, t, 1) end
  love.graphics.setDepthMode("lequal", true)
  love.graphics.setBlendMode("replace")
end

return NameTag
