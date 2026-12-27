-- The hub's configuration: defaults, the operator's file, validation.
--
-- The file is Lua table syntax (comments allowed), read as DATA: it runs in
-- an empty environment, so it can't call functions, require modules or
-- touch files.  See hub_config.example.lua for every key.
--
--   local cfg, problems = Config.load(path)   -- nil, problems on a bad file
--   Config.defaults() -> a fresh default table

local Config = {}

local DEFAULTS = {
  name = "LINK HUB",
  bind = "*",                -- interface every socket binds ("127.0.0.1": this PC only)
  port = 7778,               -- TCP: the pokeserver protocol (short codes, tournaments)
  udpPort = nil,             -- UDP (ENet): rendezvous, ENet relay, GTS; default = port
  publicAddress = nil,       -- this hub's public IPv4, printed in the world code
  lanAddress = nil,          -- its LAN IPv4 (default: detected)
  dataDir = "hub-data",      -- relative to the config file's folder

  relay = {
    enabled = true,
    bytesPerSecond = 65536,  -- per pair, each direction combined
    burstBytes = 262144,
    queueBytes = 1048576,    -- a pair further behind than this is cut
    roomTtl = 1800,          -- seconds a hosted code waits for its guest
    maxRooms = 1000,         -- relayed pairs (2 players each)
    preQueue = 64,           -- messages a host may send before its guest arrives
  },
  rendezvous = {
    enabled = true,
    maxTickets = 4000,
    ticketTtl = 7200,
    ticketsPerIp = 8,
    introductionsPerTicket = 64,
  },
  tournaments = {
    enabled = true,
    max = 32,
    maxPlayers = 32,
    resultTimeout = 90,      -- seconds to wait for the second side's result
    lobbyTtl = 3600,         -- an unstarted tournament closes after this
  },
  gts = {
    enabled = false,
    name = nil,              -- shown in the GTS title (default: hub name)
    pools = {},              -- { dppt = { platinum = "<install>/data/generated", ... }, ... }
    dataMode = "lean",       -- "lean": species/moves/items only; "full": Data:load
    expireDays = 30,         -- deposits go back to their owner after this (0 = never)
    maxDeposits = 500,       -- per pool
  },
  world = {
    enabled = false,
    port = 7779,             -- its own UDP port
    name = "HUB WORLD",
    game = nil,              -- "platinum", "emerald", ...
    data = nil,              -- that game's <install>/data/generated
    cap = 16,                -- 2..1000 (a server/VPS hub; player-hosted worlds stay at 16)
    public = true,           -- listed, chat filter on; modded games welcome (only "offline-only" mods refused) -- onlmods1
    filter = nil,            -- chat filter override (nil: on when public)
    gts = true,              -- members reach the hub GTS from inside the world
  },
  -- MORE WORLDS, one per game (a world's maps are its game's): each entry
  -- is a `world` table with its own game, data and UDP port, e.g.
  --   worlds = { { game = "emerald", data = "/srv/emerald", port = 7781 }, ... }
  -- Unset keys come from `world` (name: "<GAME> WORLD").
  worlds = {},
  caps = {
    tcpConnections = 1100,   -- up to ~1000 players at once (a VPS hub)
    enetPeers = 1100,        -- ENet allows up to 4095
    perIp = 16,              -- connections from one address (TCP + UDP)
    messagesPerSecond = 30,  -- control messages per connection
    messageBurst = 120,
    idleSeconds = 60,        -- a connection that never says anything is dropped
  },
  admin = {
    key = "",                -- empty: admin commands off.  At least 12 characters.
    localOnly = true,        -- admin commands only from this machine
  },
  log = {
    level = "info",
    file = true,
    keepDays = 14,
    addresses = false,       -- full IPs in the log (default: last octet hidden)
  },
  statusSeconds = 30,        -- <dataDir>/status.json refresh
  -- DISCORD (src/online/hub/DiscordHub.lua, docs/discord-setup.md), all
  -- OPTIONAL: games sign in with Discord on their own (public client), and
  -- private lobbies never need a hub. A hub adds: linking a Discord account
  -- to the hub's world identity, https invite pages, the /invite /join bot.
  -- The secrets are NEVER here: POKEPORT_DISCORD_CLIENT_SECRET and
  -- POKEPORT_DISCORD_BOT_TOKEN are environment variables of the hub only.
  discord = {
    enabled = false,
    applicationId = "1541283827459170324", -- public
    publicUrl = "",          -- this hub's https address (TLS proxy in front), e.g. "https://hub.example.org"
    httpPort = 7800,         -- the HTTP port the proxy forwards to (callback, invite pages, bot)
    httpBind = "127.0.0.1",  -- behind a proxy on this machine; "*" when the hub serves HTTP itself
    publicKey = "",          -- the app's interactions PUBLIC key (hex), for the bot's slash commands
    bot = false,             -- answer /invite and /join (needs publicKey; registering needs the bot token)
    sessionDays = 180,       -- a hub link lasts this long without use
    invites = true,          -- xbi1: route Discord invites for devices without the Social SDK (Xbox), DiscordInvites.lua
    dmInvites = true,        -- xbi1: DM an invite through the bot to someone not in the game (needs POKEPORT_DISCORD_BOT_TOKEN)
  },
  -- OUTPOSTS (src/online/hub/OutpostHub.lua, COLOSSEUM_PLUS.md 43.35) -- build5: Colosseum+ players' bases (seen on other
  -- players' roads) and shared blueprints, stored under <dataDir>/outpost; caps per player
  outpost = { enabled = true, baseMax = 32000, bpMax = 44000, bpPerAccount = 24, roomsPerAccount = 16, putEvery = 8, bpEvery = 20,
              listPage = 24, maxBlueprints = 5000, maxAccounts = 20000, reportHide = 3, basesMax = 6, saveSeconds = 5 },
  -- acct1: LINK HUB ACCOUNTS (src/online/hub/AccountHub.lua, docs/online-accounts.md): unique usernames without Discord,
  -- recovery codes (only a salted slow hash kept), device keys; `blockedWords` (optional list) adds to the name filter
  accounts = { enabled = true, maxAccounts = 200000, claimsPerHour = 5, recoverPerWindow = 10, recoverWindow = 900,
               failsBeforeLock = 5, lockSeconds = 900, lockMaxSeconds = 86400, renameDays = 7, holdDays = 30,
               maxDevices = 12, saveSeconds = 5 },
  test = {                   -- for the test harnesses only
    simulateBlockedPunch = false,
  },
}

local function copy(v)
  if type(v) ~= "table" then return v end
  local out = {}
  for k, x in pairs(v) do out[k] = copy(x) end
  return out
end

function Config.defaults() return copy(DEFAULTS) end

-- keys whose default is "not set"
local OPTIONAL = { udpPort = true, publicAddress = true, lanAddress = true,
                   ["gts.name"] = true, ["world.game"] = true, ["world.data"] = true,
                   ["world.filter"] = true, ["accounts.blockedWords"] = true, -- acct1: blockedWords
                   ["accounts.worldAddrs"] = true } -- priv3: extra "ip:port" a hub world is reached at (proxy / NAT), for address-bound world proofs

-- merge `over` into `base` key by key (tables recursively, except the pool
-- map, which the file replaces whole)
local function merge(base, over, path, problems)
  for k, v in pairs(over) do
    local here = path and (path .. "." .. tostring(k)) or tostring(k)
    local d = base[k]
    if here == "gts.pools" or here == "worlds" then
      if type(v) == "table" then base[k] = copy(v)
      else problems[#problems + 1] = "gts.pools: expected a table" end
    elseif type(d) == "table" and type(v) == "table" then
      merge(d, v, here, problems)
    elseif d == nil then
      if OPTIONAL[here] then
        base[k] = copy(v)
      else
        problems[#problems + 1] = ("%s: unknown key (ignored)"):format(here)
      end
    elseif type(d) ~= type(v) then
      problems[#problems + 1] = ("%s: expected %s, got %s (default kept)"):format(here, type(d), type(v))
    else
      base[k] = copy(v)
    end
  end
end

local function portOk(p) return type(p) == "number" and p % 1 == 0 and p >= 1 and p <= 65535 end

-- fatal problems make load() fail; warnings ride along
function Config.validate(cfg)
  local fatal, warn = {}, {}
  if not portOk(cfg.port) then fatal[#fatal + 1] = "port must be 1..65535" end
  cfg.udpPort = cfg.udpPort or cfg.port
  if not portOk(cfg.udpPort) then fatal[#fatal + 1] = "udpPort must be 1..65535" end
  if cfg.world.enabled then
    if not portOk(cfg.world.port) then fatal[#fatal + 1] = "world.port must be 1..65535" end
    if cfg.world.port == cfg.udpPort then fatal[#fatal + 1] = "world.port must differ from udpPort" end
    if type(cfg.world.game) ~= "string" or type(cfg.world.data) ~= "string" then
      fatal[#fatal + 1] = "world.game and world.data are needed when the world is on"
    end
    cfg.world.cap = math.max(2, math.min(1000, math.floor(tonumber(cfg.world.cap) or 16)))
  end
  if cfg.gts.enabled then
    local n = 0
    for pool, games in pairs(cfg.gts.pools) do
      if type(games) ~= "table" then
        fatal[#fatal + 1] = ("gts.pools.%s must be { game = dataDir, ... }"):format(tostring(pool))
      else
        for game, dir in pairs(games) do
          if type(game) ~= "string" or type(dir) ~= "string" then
            fatal[#fatal + 1] = ("gts.pools.%s: entries are game = \"<dir>\""):format(tostring(pool))
          end
          n = n + 1
        end
      end
    end
    if n == 0 then fatal[#fatal + 1] = "gts is on but gts.pools names no game data (the hub refuses a GTS without data)" end
    if cfg.gts.dataMode ~= "lean" and cfg.gts.dataMode ~= "full" then
      fatal[#fatal + 1] = "gts.dataMode is \"lean\" or \"full\""
    end
  end
  -- the extra worlds: fill from `world`, check ports and data
  local list, used = {}, { [cfg.udpPort] = "udpPort" }
  if cfg.world.enabled then used[cfg.world.port] = "world.port" end
  if type(cfg.worlds) ~= "table" then cfg.worlds = {} end
  for i, w in ipairs(cfg.worlds) do
    local here = ("worlds[%d]"):format(i)
    if type(w) ~= "table" then
      fatal[#fatal + 1] = here .. " must be a table"
    else
      local e = {}
      for k, v in pairs(cfg.world) do e[k] = v end
      for k, v in pairs(w) do e[k] = v end
      e.enabled = w.enabled ~= false
      if type(e.game) ~= "string" or type(e.data) ~= "string" then
        fatal[#fatal + 1] = here .. ": game and data are needed"
      end
      e.port = tonumber(w.port)
      if not portOk(e.port) then
        fatal[#fatal + 1] = here .. ": port must be 1..65535 (each world has its own)"
      elseif used[e.port] then
        fatal[#fatal + 1] = ("%s: port %d is already %s"):format(here, e.port, used[e.port])
      else
        used[e.port] = here
      end
      if w.name == nil then e.name = (tostring(e.game or "HUB")):upper() .. " WORLD" end
      e.cap = math.max(2, math.min(1000, math.floor(tonumber(e.cap) or 16)))
      if e.enabled then list[#list + 1] = e end
    end
  end
  cfg.worlds = list
  local key = cfg.admin.key
  if type(key) ~= "string" then key = "" cfg.admin.key = "" end
  if key ~= "" and #key < 12 then
    fatal[#fatal + 1] = "admin.key must be at least 12 characters (or empty to turn admin off)"
  end
  if key == "change-me-please" then
    fatal[#fatal + 1] = "admin.key is still the example value; pick your own"
  end
  if cfg.publicAddress ~= nil and type(cfg.publicAddress) ~= "string" then
    fatal[#fatal + 1] = "publicAddress is a string"
  end
  if cfg.discord.enabled then -- discord1
    if not portOk(cfg.discord.httpPort) then fatal[#fatal + 1] = "discord.httpPort must be 1..65535" end
    if cfg.discord.publicUrl == "" then
      warn[#warn + 1] = "discord.publicUrl is empty: Discord can't send players back here (hub sign-in off)"
    elseif not cfg.discord.publicUrl:match("^https?://[%w%.%-:%[%]]+/?$") then
      fatal[#fatal + 1] = "discord.publicUrl is a base address like \"https://hub.example.org\""
    end
    if cfg.discord.bot and not tostring(cfg.discord.publicKey):match("^%x+$") then
      warn[#warn + 1] = "discord.bot needs discord.publicKey (the app's public key, hex); the bot stays off"
    end
  end
  if not (cfg.relay.enabled or cfg.rendezvous.enabled or cfg.tournaments.enabled
          or cfg.gts.enabled or cfg.world.enabled or #cfg.worlds > 0) then
    warn[#warn + 1] = "every service is off; the hub will do nothing"
  end
  return fatal, warn
end

-- the file as data: an empty environment, no functions
function Config.parse(text, name)
  local chunk, err = loadstring(text, "=" .. (name or "config"))
  if not chunk then return nil, err end
  local env = {}
  setfenv(chunk, env)
  local ok, result = pcall(chunk)
  if not ok then return nil, result end
  if type(result) ~= "table" then
    -- `key = value` lines without a `return { ... }` land in the env
    result = env
  end
  return result
end

-- cfg | nil, problems ; cfg.warnings holds the non-fatal ones
function Config.load(path, overrides)
  local cfg = Config.defaults()
  local problems = {}
  local base = "."
  if path then
    local f = io.open(path, "rb")
    if not f then return nil, { "can't open config file " .. tostring(path) } end
    local text = f:read("*a")
    f:close()
    local t, err = Config.parse(text, path)
    if not t then return nil, { "config file: " .. tostring(err) } end
    merge(cfg, t, nil, problems)
    base = (tostring(path):gsub("\\", "/"):match("^(.*)/[^/]*$")) or "."
  end
  if overrides then merge(cfg, overrides, nil, problems) end
  local Files = require("src.online.hub.Files")
  if not path then
    -- no config file: never drop runtime data into whatever folder the hub
    -- was started from (it may be the game's source tree)
    local home = os.getenv("POKEPORT_HUB_HOME") or os.getenv("APPDATA") or os.getenv("HOME")
    base = home and (Files.clean(home) .. "/pokeport-link-hub") or "."
  end
  cfg.dataDir = Files.join(base, cfg.dataDir)
  local fatal, warn = Config.validate(cfg)
  for _, p in ipairs(warn) do problems[#problems + 1] = p end
  if #fatal > 0 then
    for _, p in ipairs(problems) do fatal[#fatal + 1] = p end
    return nil, fatal
  end
  cfg.warnings = problems
  return cfg
end

return Config
