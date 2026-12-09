-- Round 117: the Remote Bombs (ITEM_REMOTE_BOMBS $08, Belari's trade after Kinstone 28's world event) and GiveItem's
-- bomb case (the trade both ways).  Before this round the item went into the inventory next to the bombs and its
-- button did nothing.
--
-- CARTRIDGE BEHAVIOUR (src/item/itemBomb.c, src/playerItem/playerItemBomb.c, src/itemUtils.c GiveItem; checked
-- against the USA build's code):
--   * GiveItem, gItemMetaData[item].unk1 == 7 (ITEM_BOMBS and ITEM_REMOTE_BOMBS): item 7 -> SetInventoryValue(8, 0),
--     else SetInventoryValue(7, 0); then ModBombs(99) (and the item graphics reload).  PutItemOnSlot (before the
--     switch) has already put the new one on the button holding the same menu slot.
--   * ItemBomb: not jumping / attacking; the PLAYER_ITEM_BOMBs out are counted, at most 3 for the behaviour id 7
--     (bombs), else 1; below that: a PLAYER_ITEM_BOMB (its unk_68 = the behaviour id) at Link +
--     gUnk_0811BDAC[animationState & 6], ModBombs(-1), SFX_PLACE_OBJ.  (No bombs: the item does nothing.)
--   * PlayerItemBomb_Init: animation 5 for unk_68 == 7, else $15 (the remote bomb's look).
--   * PlayerItemBomb's update: the fuse timer counts down only while unk_68 == 7 -- a remote bomb waits.
--   * PlayerItemBomb_Action1 (lying on the ground): IsItemEquipped(ITEM_REMOTE_BOMBS) gives the button (A -> mask 1,
--     B -> mask 2, not equipped -> 0); that button newly pressed (gPlayerState.field_0x92) -> timer 0, subtimer 1:
--     the next update counts subtimer to 0 and the bomb goes off.
-- PORT: Bombs.lua keeps the bomb itself (spawn / blink / explosion / lifting); this module places the remote one
--   (ItemsR26.MODULES: use / giveItem) and wraps its update with the Action1 check.
-- SIMPLIFIED: the Action1 check runs for the remote bombs placed here (a plain bomb left lying when the trade is made
--   is not watched).
local M = {}

M.ITEM_BOMBS, M.ITEM_REMOTE = 0x07, 0x08
M.GIVE_CASE_BOMBS = 7
M.MAX = { [0x07] = 3, [0x08] = 1 }
M.ANIM_REMOTE = 0x15

local function Bm() return require("src.zelda.tmc.Bombs") end

-- IsItemEquipped(ITEM_REMOTE_BOMBS) as the button mask Action1 tests
function M.button(f)
  local eq = f.save.equip or {}
  if eq.a == M.ITEM_REMOTE then return "a" end
  if eq.b == M.ITEM_REMOTE then return "b" end
  return nil
end

-- PlayerItemBomb_Action1's remote check (the bomb lying on the ground)
function M.action1(f, b, input)
  if b.action ~= 1 or b.deleted then return false end
  local k = M.button(f)
  if not k or not (input and input.pressed and input.pressed(k)) then return false end
  b.timer, b.subtimer = 0, 1
  return true
end

-- ItemBomb for ITEM_REMOTE_BOMBS (Bombs.use keeps ITEM_BOMBS)
function M.use(p, item)
  if item ~= M.ITEM_REMOTE then return nil end
  local f = p.field
  if p.minish or p.state ~= "normal" or (p.z or 0) > 0 then return nil end
  local B = Bm()
  if (f.save.stats.bombCount or 0) <= 0 then return nil end
  if B.count(f) >= M.MAX[M.ITEM_REMOTE] then return true end
  local offs = require("src.zelda.tmc.RomTables").t("Bombs.OFFS")
  local o = offs[require("bit").band(p.animationState or 4, 6)] or offs[4]
  local b = B.spawn(f, p.x + o[1], p.y + o[2], p.layer)
  b.unk68 = M.ITEM_REMOTE -- the behaviour id: the fuse does not count
  -- PlayerItemBomb_Init: InitAnimationForceUpdate(this, unk_68 == 7 ? 5 : $15) -- the remote bomb's own animation
  b.objAnim, b.animIndex = M.ANIM_REMOTE, M.ANIM_REMOTE
  if b.anim and b.anim.set and f.assets and f.assets.sprite then b.anim:set(f.assets:sprite(b.sprite), M.ANIM_REMOTE, true) end
  b.remote117 = true
  b.init117 = true -- PlayerItemBomb_Init runs on its first update (Bombs.spawn starts it in action 1)
  local up = b.extUpdate
  b.extUpdate = function(dd, me, input)
    if me.init117 then me.init117 = nil else M.action1(f, me, input) end
    return up(dd, me, input)
  end
  B.mod(f, -1)
  f:sound(0x104) -- SFX_PLACE_OBJ
  return true
end

-- GiveItem case 7 (ItemsR26.giveItem; returns nil: the caller still sets the inventory and shows the text)
function M.giveItem(f, item)
  local mm = f.assets and f.assets.manifest and f.assets.manifest.itemMeta
  local meta = mm and mm[item]
  if not meta or meta.unk1 ~= M.GIVE_CASE_BOMBS then return nil end
  local other = item == M.ITEM_BOMBS and M.ITEM_REMOTE or M.ITEM_BOMBS
  f.save.items[other] = nil -- SetInventoryValue(other, 0)
  Bm().mod(f, 99)
  return nil
end

return M
