-- Round 27 (team A): one dispatcher for the overworld story, side systems and
-- leftover overworld enemies, so the shared files (Enemies.lua, Dungeon.lua,
-- Field.lua, Native.lua) carry a single anchored line per hook.  It mirrors
-- team B's R26.lua.  Each module listed in R27A.MODULES may export any of:
--   M.spawnEnemy(E, dat, def)  -> entity | false (drop it) | nil (not mine)
--   M.handles(e) / M.update(E, e) -> the enemy's per-frame code (after the
--       round 26 dispatchers, so only ids nobody else claims reach it)
--   M.spawnObject(d, e)       -> entity | false | nil   (Dungeon:spawnObject)
--   M.spawnManager(d, m, dat) -> true | nil              (Dungeon:spawnManager)
--   M.spawnProjectile(d, dat) -> entity | false | nil    (Dungeon:spawnProjectile)
--   M.roomInit(f)             -> after the room's lists, room code and R26
--   M.giveItem(f, item, param) -> true when the item was fully handled here
--       (Field:giveItem; the item message is still shown by the caller)
--   M.frame(f, input)         -> true = this frame belongs to a screen of the
--       module (Field:update stops after the fade / BG3 steps)
--   M.draw(f, font)           -> over the HUD and the pause menu, under the
--       message box
-- Script natives: a module registers its ports into Native.N when it is
-- required (R27A.natives() is called from Native.call's first use).
-- A module that does not exist yet is skipped; any other load error is raised.
local R = {}

R.MODULES = {
  "src.zelda.tmc.Story27Town", "src.zelda.tmc.Story27Town2", "src.zelda.tmc.Story27Minish",
  "src.zelda.tmc.Story27Cutscene", "src.zelda.tmc.Kinstone27", "src.zelda.tmc.Figurines",
  "src.zelda.tmc.SideQuests27", "src.zelda.tmc.EnemyField3",
  "src.zelda.tmc.Story45", -- round 45: Western Woods North / Castor Wilds room code, the takeover scene's native
  "src.zelda.tmc.Shop45", -- round 45: ITEM_FOR_SALE + BuyItem (Syrup's Wake-Up Mushroom)
  "src.zelda.tmc.Jar45", -- round 45: JAR_PORTAL (Rem's shop)
  "src.zelda.tmc.Story46", -- round 46: Lon Lon Ranch / ranch house room code (Talon's lost key)
  "src.zelda.tmc.Swamp46", -- round 46: SURFACE_SWAMP (Castor Wilds' marsh; the boots cross it)
  "src.zelda.tmc.Story47", -- round 47: Castor Wilds' Darknut cave, the Bow's crack, Wind Ruins room code
  "src.zelda.tmc.Armos49", -- round 49: armos_data round trip through the Armos interiors (sub_080300C4 / 080300E8)
  "src.zelda.tmc.Cracked86", -- round 86: cracked floor (SurfaceAction_7 -> CRACKING_GROUND -> a pit)
  "src.zelda.tmc.Conveyor88", -- round 88: conveyor surfaces (SURFACE_D / E / F / 10, conveyer_push)
  "src.zelda.tmc.FourSword89", -- round 89: a clone tile is free again once its clone leaves it (CloneTile TILE_TYPE_789)
  "src.zelda.tmc.Stall94", -- stall94: the festival stall's items (cutsceneMiscObject.c types 3 / 4 / $15)
  "src.zelda.tmc.Carry95", -- bugs95: a lifted bush / rock / sign drawn and thrown as PLAYER_ITEM_HELD_OBJECT
  "src.zelda.tmc.Bomb96", -- round 96: a bomb lying over a pit / water / lava / swamp is gone (sub_0800442E)
  "src.zelda.tmc.Arrow96", -- round 96: an arrow's layer by act tile (sub_0800451C), tile flag $80 lets it fly on
  "src.zelda.tmc.Roll97", -- round 97: the roll's speed / length / no-damage frames from ANIM_ROLL's keyframes
  "src.zelda.tmc.Jar97", -- round 97: an enemy the Gust Jar swallows dies (GenericDeath; ENEMY_50 copies deleted)
  "src.zelda.tmc.Lift98", -- bug98: a lifted bush / grass / rock / sign lands as its FX (never BreakPot's item = FX type)
  "src.zelda.tmc.Grab99", -- round 99: collision handler 15 grabs (never hurts); WALL_MASTER's timers / hitType $75 (wallMaster.c)
  "src.zelda.tmc.Door100", -- round 100: BOSS_DOOR type2 1 shuts behind Link (bossDoor.c actions 4 / 5 / 6)
  "src.zelda.tmc.Shield101", -- round 101: a shield block gives Link the shield's iframes (playerItemShield.c)
  "src.zelda.tmc.Spiral101", -- round 101: the Four Sword's spiral beam from the spin (itemSword.c sub_08075738), not the swing
  "src.zelda.tmc.Gate101", -- gate101: area warps only off door act tiles; the flag-gated room code the port skipped
  "src.zelda.tmc.DropRando103", -- round 103: ZELDA RANDOMIZER item drops (OURS; Drops.randomDrop wrapped, off = untouched)
  "src.zelda.tmc.Follow104", -- round 104: the Zelda follower across room changes (CreateZeldaFollower faces down; a scroll keeps her history)
  "src.zelda.tmc.Jar103", -- round 103: a swallowed V1 dark magic dies through its OnDeath (frees its ball: unk_84 0, hitType $2B)
  "src.zelda.tmc.Vaati103", -- round 103: Vaati Reborn's eye writes reach the body after the body's update (the cartridge's list order)
  "src.zelda.tmc.Scrub104", -- round 104: BUSINESS_SCRUB_PROLOGUE ($5B), the shield lesson outside the castle (gate101 loads its list)
  "src.zelda.tmc.Ceremony104", -- round 104: the garden ceremony's chest / sword type actions (cutsceneMiscObject.c types $A / $B)
  "src.zelda.tmc.Timer105", -- round 105: the bell timer stops at the statue platform (sub_080534AC), counts at locationIndex 29
  "src.zelda.tmc.Portal105", -- round 105: PLAYER_USEPORTAL is COLLISION_OFF (no hits on the jump / stand / shrink)
  "src.zelda.tmc.Tennis105", -- round 105: a clone's sword is its own contactedEntity for V3's tennis balls (sub_080ACB40)
  "src.zelda.tmc.TimeUp106", -- round 106: the bell timer's time-up: MenuFadeIn(5, 6), Zelda's statue (aux cutscene), GAME OVER
  "src.zelda.tmc.Hurt106", -- round 106: Vaati's Wrath's parts take the swing's own hurtType (the Four Sword: 4 on the downed body)
  "src.zelda.tmc.VaatiAppears107", -- round 107: Vaati appears outside the castle, the walls, the Moblins, Ezlo's origin story
  "src.zelda.tmc.Aux107", -- round 107: the aux cutscene room (LoadAuxiliaryRoom: no lists / room code), frozen field under it
  "src.zelda.tmc.Drops107", -- round 107: GiveItemWithCutscene's shells -> 50 Rupees once every figurine is had
  "src.zelda.tmc.Rooms107", -- round 107: Hyrule Town's houses' room code (Stockwell's goods, the Post Office, the Inn, ...)
  "src.zelda.tmc.Rooms108", -- round 108: the rest of the room-code scan (the Inn / Simon beds, Simon's Simulation, castle doors, ...)
  "src.zelda.tmc.Vaati108", -- round 108: VAATI_APPARATE_MANAGER, the ripple when Vaati appears / vanishes (BG3 priority 0)
  "src.zelda.tmc.Chuchu108", -- round 108: the Deepwood boss room's first entry (the ChuChu aux cutscene in the Minish Woods)
  "src.zelda.tmc.ToDBg107", -- round 107: the Temple of Droplets' shafts of light (TEMPLE_OF_DROPLETS_MANAGER's BG3)
  "src.zelda.tmc.Biggoron109", -- round 109: BIG_GORON (bigGoron.c), the Veil Falls top's BG1 / static BG, the Mirror Shield trade, the Biggoron timer
  "src.zelda.tmc.Rooms109", -- round 109: SetWorldMapPos (SchoolWest, the Wind Tribe tower's entrance and roof)
  "src.zelda.tmc.WorldEvent110", -- round 110: world event 19 (the Biggoron rises) in an aux room, the KINSTONE_SPARK
  "src.zelda.tmc.WorldEvent111", -- round 111: world events 12 / 14 / 17 / 18 / 23 in the aux room, sub_08018C58 in Hyrule Town
  "src.zelda.tmc.MinishTalk111", -- round 111: Minish Link talks / fuses only with INTERACTION_TALK_MINISH / FUSE entries (no townspeople)
  "src.zelda.tmc.JumpOut112", -- round 112: jump_status $41 -- Link let go by a Rupee Like / Ghini / Enemy50 hops out and lands
  "src.zelda.tmc.ChoiceJump112", -- round 112: a message choice's own next text ($05 hi lo), CheckMessageEqual
  "src.zelda.tmc.NpcTalk112", -- round 112: the Forest / SmallTown / Town Minish, Wind Tribe, Gregal, Goron and Castor statue natives
  "src.zelda.tmc.GoronShop113", -- round 113: the Goron Merchant's Kinstone shop (GORON_MERCHANT_SHOP_MANAGER $31, his four natives)
  "src.zelda.tmc.Natives114", -- round 114: the bed rest (sub_0804E864), scripted fusers' own fusion (sub_0807F650), sub_0807FBB4, sub_080A0464
  "src.zelda.tmc.Natives115", -- round 115: the intro's Zelda-leaves aux cutscene (sub_080536A8 / 368C / 3634), the element's script_PlayerGetElement
  "src.zelda.tmc.Wallet117", -- round 117: GiveItem case $10 (walletType + 1, max 3)
  "src.zelda.tmc.Capture121", -- round 121: a captured Link is COLLISION_OFF (sub_08017F40): no hurt while a Rupee Like / Ghini / Enemy50 holds him
  "src.zelda.tmc.Capture122", -- round 122: the captures' PlayerCanBeMoved test (Rupee Like, Ghini)
  "src.zelda.tmc.Charm123", -- round 123: CalculateDamage's charms (Nayru / 4, Farore / 2 on Link; Farore 3/2, Din x2 by items)
  "src.zelda.tmc.Charm124", -- round 124: the same charms on the bosses' own sword / arrow / bomb paths
  "src.zelda.tmc.View124", -- round 124: the wide view keeps the Cloud Tops and the ground apart
  "src.zelda.tmc.Valley125", -- round 125: the graves' push at the cartridge's probe tile; the forest maze's AR_HAS_NO_ENEMIES (no map cursor)
  "src.zelda.tmc.Fusion125", -- round 125: the world-event view applies Hyrule Town's region tile swap
  "src.zelda.tmc.FuseScan126", -- round 126: the scripted-fuser scan follows the script's flow (no reading past its end)
  "src.zelda.tmc.Slope128", -- round 128: SURFACE_SLOPE_GNDGND_V / _H slow Link by kWalkSpeedSlopeSubtractor
  "src.zelda.tmc.Moldworm133", -- round 133: MOLDWORM ($0F, moldworm.c): rises by Link, nine parts, the mouth swallows him, out of the tail
  "src.zelda.tmc.Fx138", -- round 138: SpecialFx_Init's own sound per effect type (unless type2 $40)
  "src.zelda.tmc.Death138", -- round 138: EnemyCreateDeathFX's Gust Jar rows (swallowed: drop at once; fired: animation 2)
  "src.zelda.tmc.FusionNpc139", -- round 139: the fuser's own _Fusion animation in the Kinstone window (Tingle's confetti)
  "src.zelda.tmc.FusionNpc140", -- round 140: the window's fuser for the part NPCs (body + head) and the Blade Brothers' splash
  "src.zelda.tmc.Seed141", -- round 141: the Deku seed against the shield's own hitbox, the cardinal bounce, its scrub hit by IsColliding
  "src.zelda.tmc.GentariCurtain142", -- round 142: GENTARI_CURTAIN ($58): SPECIAL_TILE_34 until M_ELDER_TALK2ND, then drawn back
  "src.zelda.tmc.TreeThorns142", -- round 142: TREE_THORNS ($9E): SPECIAL_TILE_101 / 102, the type-1 top, the contact (until fused)
  "src.zelda.tmc.Furniture142", -- round 142: FurnitureInit's case $80 frameIndex 0 (the barrel's LADDER showed frame type2)
  "src.zelda.tmc.Climb142", -- round 142: SurfaceAction_Ladder's spriteRendering.b3 = 1 (Link over a ladder object while climbing)
  "src.zelda.tmc.Menu143", -- round 143: pause / fusion window fades, BGM $80, bottles, SAVE cursor, menuScrollKeys, sleep, the window's spark
  "src.zelda.tmc.Message143", -- round 143: the message window's sounds, B-held typing, choice keys, the closing shrink
  "src.zelda.tmc.Menu144", -- round 144: Subtask_Die's frozen field while the pause menu's fade-in runs
  "src.zelda.tmc.Figurine144", -- round 144: the figurine gallery's MenuFadeIn / 32-frame fade-in / Subtask_Exit fades
  "src.zelda.tmc.Shield145", -- round 145: the shield's row knockback copied to Link (PlayerItemShield_Action1, sub_080792D8)
  "src.zelda.tmc.Rock145", -- round 145: RockProjectile's actions: the hop off the shield / a wall, the bounce after 48 frames
  "src.zelda.tmc.Ladder146", -- round 146: LADDER_UP's second tile is the one above it (COORD_TO_TILE_OFFSET(this, 0, 16))
  "src.zelda.tmc.Boom146", -- round 146: the flying boomerang drawn (Field:drawEntities gathered no sprite-less boomerang)
  "src.zelda.tmc.Rock146", -- round 146: the Octorok rock off the room's edge (IsProjectileOffScreen) and into water / a pit (sub_0800442E)
  "src.zelda.tmc.Golden147", -- round 147: TEKTITE_GOLDEN's code, the golden enemies' flag (init / OnDeath) and 100 / 200 Rupee drop
  "src.zelda.tmc.Golden148", -- round 148: OCTOROK_GOLDEN / ROPE_GOLDEN's own actions; the Golden Tektite's boomerang reset, confused gravity, priority
  "src.zelda.tmc.Effect149", -- round 149: the Wisp's curse counted down (effectTimer) and read (PL_DRUGGED: no A / B item)
  "src.zelda.tmc.Steam150", -- round 150: the Cave of Flames' steam overlay over the whole widescreen field
  "src.zelda.tmc.Effect150", -- round 150: the Wisp's curse: the aura every 64th frame, no R / A action while drugged
  "src.zelda.tmc.ZoomFix151", -- zoom fix: a zoomed view centred on Link, kept in the room / the rooms drawn around it (View.viewRect)
}

local loaded
local function mods()
  if loaded then return loaded end
  loaded = {}
  for _, name in ipairs(R.MODULES) do
    local ok, m = pcall(require, name)
    if ok then
      if type(m) == "table" then loaded[#loaded + 1] = m end
    elseif not tostring(m):find("module '" .. name .. "' not found", 1, true) then
      error(m, 0)
    end
  end
  return loaded
end
R.mods = mods
function R.reset() loaded = nil end -- tests
function R.natives() mods() end

function R.spawnEnemy(E, dat, def)
  for _, m in ipairs(mods()) do
    if m.spawnEnemy then local x = m.spawnEnemy(E, dat, def) if x ~= nil then return x end end
  end
  return nil
end

function R.handles(e)
  if e.r27a ~= nil then return e.r27a ~= false end
  for _, m in ipairs(mods()) do
    if m.handles and m.handles(e) then e.r27a = m return true end
  end
  e.r27a = false
  return false
end
function R.update(E, e)
  local m = e.r27a
  if m then return m.update(E, e) end
end

local function first(fn, ...)
  for _, m in ipairs(mods()) do
    if m[fn] then local x = m[fn](...) if x ~= nil then return x end end
  end
  return nil
end
function R.spawnObject(d, e) return first("spawnObject", d, e) end
function R.spawnManager(d, m, dat) return first("spawnManager", d, m, dat) end
function R.spawnProjectile(d, dat) return first("spawnProjectile", d, dat) end

function R.roomInit(f)
  for _, m in ipairs(mods()) do
    if m.roomInit then m.roomInit(f) end
  end
end

function R.giveItem(f, item, param)
  for _, m in ipairs(mods()) do
    if m.giveItem and m.giveItem(f, item, param) then return true end
  end
  return false
end

function R.frame(f, input)
  local stop = false
  for _, m in ipairs(mods()) do
    if m.frame and m.frame(f, input) then stop = true end
  end
  return stop
end

function R.draw(f, font)
  for _, m in ipairs(mods()) do
    if m.draw then m.draw(f, font) end
  end
end

-- a manager / room-level updater with no sprite (team B's R26.ticker)
function R.ticker(d, fn, fields) return require("src.zelda.tmc.R26").ticker(d, fn, fields) end

return R
