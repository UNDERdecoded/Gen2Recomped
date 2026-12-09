-- Round 117: the wallet upgrades (the Big Wallet from Stockwell's shop, the wallet Great Fairy) and the Rupee cap.
--
-- CARTRIDGE BEHAVIOUR (src/itemUtils.c GiveItem, src/common.c ModRupees; checked against the USA build's code):
--   GiveItem: after SetInventoryValue, the switch on gItemMetaData[item].unk1 -- case $10 (ITEM_WALLET):
--     gSave.stats.walletType += 1, then capped at 3.
--   ModRupees(delta): rupees = rupees + delta, below 0 -> 0, above gWalletSizes[gSave.stats.walletType].size -> that
--     size (gWalletSizes: {u16 size, u16 iconStartTile} x 4, read from the player's ROM: RomTables "Hud.WALLET").
-- The port kept one fixed cap (stats.maxRupees = 100 from a new file) and GiveItem's case $10 was missing: buying the
-- Big Wallet took the 80 Rupees and still capped every Rupee at 100 (the HUD's wallet icon never changed either).
local M = {}

M.GIVE_CASE_WALLET = 0x10 -- gItemMetaData unk1
M.MAX_TYPE = 3

local function sizes()
  if M._sizes then return M._sizes end
  local ok, t = pcall(function() return require("src.zelda.tmc.RomTables").t("Hud.WALLET") end)
  return ok and t or nil
end
M.sizes = sizes

-- gWalletSizes[walletType].size, or the stats' old cap when the table is not there
function M.cap(s)
  local t = sizes()
  local w = t and t[s.walletType or 0]
  if w and w[1] then return w[1] end
  return s.maxRupees or 999
end

-- Field:modStat("rupees") keeps its own min/max; this sets the cap it reads first
function M.sync(s)
  local t = sizes()
  local w = t and t[s.walletType or 0]
  if w and w[1] then s.maxRupees = w[1] end
end

-- R27A giveItem hook: GiveItem case $10.  Returns nil: the item still goes into the inventory (SetInventoryValue runs
-- before the switch) and the caller shows the message.
function M.giveItem(f, item)
  local mm = f.assets and f.assets.manifest and f.assets.manifest.itemMeta
  local meta = mm and mm[item]
  if not meta or meta.unk1 ~= M.GIVE_CASE_WALLET then return nil end
  local s = f.save.stats
  s.walletType = math.min(M.MAX_TYPE, (s.walletType or 0) + 1)
  M.sync(s)
  return nil
end

return M
