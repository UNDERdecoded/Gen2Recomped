-- The file select's last three FILE_SCREEN_OBJECTS (round 102;
-- src/object/fileScreenObjects.c), which round 5 left out:
--
--   type 23  the Link preview: Link (sprite of ANIM_DEFAULT $100, or
--            ANIM_DEFAULT_NOCAP $400 before EZERO_1ST) + 4 (walking) +
--            PAS_SOUTH, at gUnk_08121D54[23] ($80, $48), in the player's
--            palette (GetPlayerPalette -> OBJ palette $16); L + a direction
--            turns him, L + B stops / starts his walk (only on the file
--            list, gUI.lastState 0);
--   type 24  the sword: the best of ITEM_SMITH_SWORD .. ITEM_FOURSWORD (items
--            1-6) as its item sprite ($142, animation = the item), at
--            ($C0, $42);
--   type 25  the staff-roll mark (gSave.saw_staffroll), frame $25 of the
--            file screen's sprite $145 at ($C8, $32).
-- All three show only while sub_0808E950 holds: the list, view, copy and
-- erase states with a valid file under the cursor.

local bit = require("bit")
local band, bor, lshift = bit.band, bit.bor, bit.lshift

local M = {}

M.LINK_X, M.LINK_Y = 0x80, 0x48        -- gUnk_08121D54[23]
M.SWORD_X, M.SWORD_Y = 0xC0, 0x42      -- gUnk_08121D54[24]
M.MARK_X, M.MARK_Y, M.MARK_FRAME = 0xC8, 0x32, 0x25   -- gUnk_08121D54[25] ($A5: a fixed frame)
M.SPRITE_ITEMS = 0x142
M.FLAG_EZERO_1ST = 0x14
M.PAS = { up = 0, right = 1, down = 2, left = 3 }

local SHOWN = { list = true, view = true, copy = true, erase = true }

function M.file(fs)
  if not SHOWN[fs.state] then return nil end
  local f = fs.files and fs.files[(fs.row or 0) + 1]
  if type(f) ~= "table" or f.noFile then return nil end
  return f
end

-- the best sword (type 24): items 6 .. 1
function M.sword(f)
  local items = f and f.items or {}
  for i = 6, 1, -1 do if (items[i] or 0) ~= 0 then return i end end
  return nil
end

function M.hasCap(f)
  local g = f and f.flags and f.flags.global
  return g ~= nil and g[M.FLAG_EZERO_1ST] == true
end

-- Link's animation (type 23): {sprite, index}
function M.linkAnim(fs, f)
  local base = M.hasCap(f) and 0x100 or 0x400
  local walk = fs.linkWalk102 == nil and 4 or fs.linkWalk102
  local id = base + walk + (fs.linkFace102 or M.PAS.down)
  return math.floor(id / 256), id % 256
end

-- per frame (FileSelect:update): L + a direction / B on the list
function M.update(fs, input)
  -- round 102: R on a valid file opens OPTIONS (sub_08050940's R_BUTTON case)
  if fs.state == "list" and input and input.pressed and input.pressed("r") and not (input.down and input.down("l")) then
    local f = fs.files and fs.files[(fs.row or 0) + 1]
    if type(f) == "table" and not f.noFile then require("src.zelda.tmc.Options102").enter(fs); return true end
  end
  if fs.state ~= "list" or not (input and input.down and input.down("l")) then return false end
  local turned = false
  for dir, v in pairs(M.PAS) do
    if input.pressed(dir) then fs.linkFace102 = v; turned = true end
  end
  if input.pressed("b") then fs.linkWalk102 = (fs.linkWalk102 == 0) and 4 or 0; turned = true end
  return turned
end

-- into the PPU picture (before it is rendered): the sword and the mark
function M.drawPpu(fs)
  local f = M.file(fs)
  if not f then return end
  local p, A = fs.ppu, fs.A
  local sw = M.sword(f)
  if sw then
    local s = A:sprite(M.SPRITE_ITEMS)
    local keys = s and s.anims and s.anims[sw]
    local fr = keys and keys[1] and keys[1][1]
    local frame = fr and s.frames[fr]
    if frame and s.gfxRaw then
      -- LoadSwapGFX into the item slot the pause menu also uses ($360)
      p:write(0x06010000 + 0x360 * 32, s.gfxRaw, frame[3] * 32, 0x100)
      p:drawDirect(M.SPRITE_ITEMS, fr, { x = M.SWORD_X, y = M.SWORD_Y, _4 = 0x400, _6 = 0, _8 = bor(0x800, 0xE000, 0x360) })
    end
  end
  if f.sawStaffroll then
    p:drawDirect(require("src.zelda.tmc.FileSelect").SPRITE, M.MARK_FRAME,
      { x = M.MARK_X, y = M.MARK_Y, _4 = 0, _6 = 0, _8 = 0x400 })
  end
end

-- over the rendered picture: Link (his own sprite and palette)
function M.drawLink(fs)
  local f = M.file(fs)
  if not f then fs.linkAnim102 = nil return end
  local A = fs.A
  local sprite, index = M.linkAnim(fs, f)
  local Anim = require("src.zelda.tmc.Anim")
  local a = fs.linkAnim102
  if not a or a.id ~= sprite * 256 + index then
    a = { id = sprite * 256 + index, anim = Anim.new() }
    a.anim:set(A:sprite(sprite), index, true)
    fs.linkAnim102 = a
  else
    a.anim:update(1)
  end
  local frame = a.anim.frame
  if not frame or frame == 0xFF then return end
  local img, ox, oy = A:spriteFrame(sprite, frame, A:objPalette(0x16), "fslink")
  if not img then return end
  local g = love.graphics
  g.setColor(1, 1, 1, 1)
  -- flipX when facing west (spriteSettings.flipX = animationState == 3)
  local flip = (fs.linkFace102 == M.PAS.left)
  if a.anim:hflip() then flip = not flip end
  if flip then g.draw(img, M.LINK_X - ox, M.LINK_Y + oy, 0, -1, 1)
  else g.draw(img, M.LINK_X + ox, M.LINK_Y + oy) end
end

return M
