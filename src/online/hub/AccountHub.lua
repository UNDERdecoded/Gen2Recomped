-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct1: LINK HUB ACCOUNTS (config `accounts`, docs/online-accounts.md).
-- A username for every player, with or without Discord: one name table for
-- the whole hub (Discord-linked accounts included), unique by skeleton
-- (case, separators and look-alikes folded: src/online/accounts/Names.lua).
-- The hub is single-threaded and a claim checks and takes the name in one
-- step, so two claims at once can never both win.
--
-- What the hub keeps (<dataDir>/accounts/accounts.json):
--   * per account: id (random), name, skeleton, device keys as SHA-256
--     hashes only, the recovery code as PBKDF2-HMAC-SHA256 (own salt,
--     Kdf.HUB_ITERS) only, code seals (Seal.lua: the new code locked with
--     the old one - the hub can't open them), Discord user id if linked.
--   * names held after a rename (holdDays) for their old owner.
-- Never kept, never logged: recovery codes, device keys, Discord sessions.
-- Lockouts and rate counters live in memory (a restart resets them).
--
-- TCP line messages (the pokeserver port, one answer each; acct_error
-- { reason, text } for any refusal):
--   acct_info                         -> acct_info { rules }
--   acct_check {name}                 -> acct_name { name, free, reason?, text? }
--   acct_claim {name, label?, discord?} -> acct_created { account, key, recovery, gen }
--   acct_signin {account, key, gen?}  -> acct_ok { account, gen, seals? }
--   acct_recover {name, code, revokeOthers?, label?} -> acct_created { account, key, gen }
--   acct_regen {account, key, old?}   -> acct_code { recovery, gen }
--   acct_revoke {account, key}        -> acct_ok (every other device signed out)
--   acct_rename {account, key, name}  -> acct_ok
--   acct_link_discord {account, key, discord} -> acct_ok
--   acct_signout {account, key}       -> acct_ok

local Crypto = require("src.online.discord.Crypto")
local Kdf = require("src.online.accounts.Kdf")
local Names = require("src.online.accounts.Names")
local RecoveryCode = require("src.online.accounts.RecoveryCode")
local Seal = require("src.online.accounts.Seal")

local AH = {}
AH.__index = AH

AH.SLOW_PER_SECOND = 20 -- slow hashes per second for the whole hub (claims, recovers, regens)
AH.MAX_SEALS = 8
AH.SIGNIN_FAILS_PER_MINUTE = 30

local function err(reason, text) return { type = "acct_error", reason = reason, text = text } end
AH.err = err

function AH.new(o)
  local cfg = o.cfg or {}
  local self = setmetatable({
    cfg = cfg, log = o.log, dataDir = o.dataDir, now = o.now or os.time, hub = o.hub, memory = o.memory,
    random = o.random or Crypto.randomBytes,
    store = { v = 1, accounts = {}, names = {}, held = {}, discord = {} },
    fails = {}, buckets = {}, slow = { at = -1, n = 0 }, dirty = false, savedAt = 0, count = 0,
    stats = { claimed = 0, recovered = 0, refused = 0, locked = 0 },
  }, AH)
  if not self.memory and self.dataDir then
    local Files = require("src.online.hub.Files")
    Files.mkdirs(self.dataDir .. "/accounts")
    local s = Files.readJson(self:storePath())
    if type(s) == "table" and type(s.accounts) == "table" and type(s.names) == "table" then
      s.held = type(s.held) == "table" and s.held or {}
      s.discord = type(s.discord) == "table" and s.discord or {}
      self.store = s
    end
  end
  for _ in pairs(self.store.accounts) do self.count = self.count + 1 end
  return self
end

function AH:storePath() return self.dataDir .. "/accounts/accounts.json" end

function AH:save(force)
  self.dirty = true
  if self.memory or not self.dataDir then self.dirty = false return end
  if force or self.now() - self.savedAt >= (tonumber(self.cfg.saveSeconds) or 5) then
    require("src.online.hub.Files").writeJson(self:storePath(), self.store)
    self.dirty, self.savedAt = false, self.now()
  end
end

function AH:update()
  if self.dirty then self:save() end
end

---------------------------------------------------------------- limits

-- at most `limit` in `window` seconds per key
function AH:allow(kind, key, limit, window)
  local id = kind .. ":" .. tostring(key)
  local b = self.buckets[id]
  local t = self.now()
  if not b or t - b.at >= window then
    b = { at = t, n = 0 }
    self.buckets[id] = b
  end
  if b.n >= limit then return false end
  b.n = b.n + 1
  return true
end

-- the slow hash has a hub-wide budget, so guessing can't eat the CPU
function AH:slowOk()
  local t = self.now()
  if self.slow.at ~= t then self.slow.at, self.slow.n = t, 0 end
  if self.slow.n >= AH.SLOW_PER_SECOND then return false end
  self.slow.n = self.slow.n + 1
  return true
end

function AH:locked(skel)
  local f = self.fails[skel]
  return f and f.untilAt and f.untilAt > self.now() and (f.untilAt - self.now()) or nil
end

function AH:failed(skel)
  local f = self.fails[skel] or { n = 0, lock = tonumber(self.cfg.lockSeconds) or 900 }
  f.n = f.n + 1
  if f.n >= (tonumber(self.cfg.failsBeforeLock) or 5) then
    f.untilAt = self.now() + f.lock
    f.lock = math.min(f.lock * 2, tonumber(self.cfg.lockMaxSeconds) or 86400)
    f.n = 0
    self.stats.locked = self.stats.locked + 1
    if self.log then self.log:warn("accounts: a name was locked after failed recovery tries") end
  end
  self.fails[skel] = f
end

---------------------------------------------------------------- helpers

local function hashKey(key) return Crypto.sha256hex("acct-device:" .. tostring(key)) end

function AH:verifyHash(code, salt, iters)
  return Crypto.hex(Kdf.pbkdf2(code, salt, iters or Kdf.HUB_ITERS))
end

function AH:newRecovery(acc)
  local code = RecoveryCode.new(self.random)
  local salt = Crypto.b64url(self.random(16))
  acc.rec = { salt = salt, iters = Kdf.HUB_ITERS, hash = self:verifyHash(RecoveryCode.parse(code), salt, Kdf.HUB_ITERS),
              gen = ((acc.rec and acc.rec.gen) or 0) + 1 }
  return code
end

function AH:newKey(acc, label)
  local key = Crypto.token(32)
  acc.keys = acc.keys or {}
  local n, oldest, oldestAt = 0, nil, math.huge
  for h, k in pairs(acc.keys) do
    n = n + 1
    if (k.lastUsed or 0) < oldestAt then oldest, oldestAt = h, k.lastUsed or 0 end
  end
  if n >= (tonumber(self.cfg.maxDevices) or 12) and oldest then acc.keys[oldest] = nil end
  acc.keys[hashKey(key)] = { created = self.now(), lastUsed = self.now(),
                             label = type(label) == "string" and label:sub(1, 24):gsub("[^%w %-_%.]", "") or nil }
  return key
end

function AH:view(acc)
  local n = 0
  for _ in pairs(acc.keys or {}) do n = n + 1 end
  return { id = acc.id, name = acc.name, discord = acc.discord and true or nil, devices = n }
end

-- the account a device key belongs to
function AH:auth(msg)
  local acc = type(msg.account) == "string" and #msg.account <= 40 and self.store.accounts[msg.account] or nil
  local key = type(msg.key) == "string" and #msg.key >= 20 and #msg.key <= 128 and msg.key or nil
  if not (acc and key) then return nil end
  local k = acc.keys and acc.keys[hashKey(key)]
  if not k then return nil end
  k.lastUsed = self.now()
  return acc, k
end

function AH:purgeHeld()
  local t = self.now()
  for sk, h in pairs(self.store.held) do
    if (h.untilAt or 0) <= t then self.store.held[sk] = nil end
  end
end

-- is this skeleton free for `forId` (nil: anyone)?
function AH:free(sk, forId)
  local owner = self.store.names[sk]
  if owner and owner ~= forId then return false end
  local h = self.store.held[sk]
  if h and h.untilAt > self.now() and h.id ~= forId then return false end
  return true
end

local TAKEN = "That name is taken."

---------------------------------------------------------------- messages

function AH:check(msg)
  local display, reason, words = Names.check(msg.name, self.cfg.blockedWords)
  if not display then return { type = "acct_name", name = tostring(msg.name or ""):sub(1, 32), free = false, reason = reason, text = words } end
  self:purgeHeld()
  local free = self:free(Names.skeleton(display))
  return { type = "acct_name", name = display, free = free, reason = (not free) and "taken" or nil, text = (not free) and TAKEN or nil }
end

function AH:claim(conn, msg)
  local ip = conn and conn.ip or "?"
  local display, reason, words = Names.check(msg.name, self.cfg.blockedWords)
  if not display then return err(reason, words) end
  local discordId
  if msg.discord ~= nil then
    local d = self.hub and self.hub.discord
    local u = d and d:userFor(msg.discord)
    if not u then return err("discord", "Sign in with Discord again.") end
    if self.store.discord[u.id] then return err("linked", "That Discord account already has a name here.") end
    discordId = u.id
  end
  if self.count >= (tonumber(self.cfg.maxAccounts) or 200000) then return err("full", "This Link Hub has no room for new names.") end
  if not self:allow("claim", ip, tonumber(self.cfg.claimsPerHour) or 5, 3600) then
    self.stats.refused = self.stats.refused + 1
    return err("slow", "Too many new names from your address. Try again later.")
  end
  -- check and take in one step (nothing yields in between)
  self:purgeHeld()
  local sk = Names.skeleton(display)
  if not self:free(sk) then return err("taken", TAKEN) end
  if not self:slowOk() then return err("busy", "The Link Hub is busy. Try again in a moment.") end
  local id
  repeat id = Crypto.b64url(self.random(12)) until not self.store.accounts[id]
  local acc = { id = id, name = display, skel = sk, created = self.now(), keys = {}, seals = {}, discord = discordId }
  local code = self:newRecovery(acc)
  local key = self:newKey(acc, msg.label)
  self.store.accounts[id] = acc
  self.store.names[sk] = id
  if discordId then self.store.discord[discordId] = id end
  self.count = self.count + 1
  self.stats.claimed = self.stats.claimed + 1
  self:save(true)
  if self.log then self.log:info("accounts: a name was claimed") end
  return { type = "acct_created", account = self:view(acc), key = key, recovery = code, gen = acc.rec.gen }
end

function AH:signin(conn, msg)
  local acc = self:auth(msg)
  if not acc then
    if not self:allow("signinfail", conn and conn.ip or "?", AH.SIGNIN_FAILS_PER_MINUTE, 60) then return err("slow", "Too many tries. Wait a minute.") end
    return err("signin", "This device is signed out. Use RECOVER with your recovery code.")
  end
  local have = tonumber(msg.gen) or 0
  local seals
  if have < acc.rec.gen then
    seals = {}
    for _, s in ipairs(acc.seals or {}) do
      if s.from >= have then seals[#seals + 1] = { from = s.from, blob = s.blob } end
    end
  end
  self:save()
  return { type = "acct_ok", account = self:view(acc), gen = acc.rec.gen, seals = seals }
end

local DUMMY_SALT = "acct-dummy-salt"

function AH:recover(conn, msg)
  local ip = conn and conn.ip or "?"
  local display = Names.check(msg.name, nil)
  local sk = display and Names.skeleton(display) or Names.skeleton(tostring(msg.name or ""):sub(1, 32))
  local NOPE = err("recover", "That name and recovery code don't match.")
  local left = self:locked(sk)
  if left then
    self.stats.refused = self.stats.refused + 1
    return err("locked", ("Too many wrong codes for that name. Try again in %d minutes."):format(math.ceil(left / 60)))
  end
  if not self:allow("recover", ip, tonumber(self.cfg.recoverPerWindow) or 10, tonumber(self.cfg.recoverWindow) or 900) then
    self.stats.refused = self.stats.refused + 1
    return err("slow", "Too many recovery tries from your address. Try again later.")
  end
  local code = RecoveryCode.parse(msg.code)
  if not code then return err("code", "That isn't a recovery code (20 letters and digits).") end
  if not self:slowOk() then return err("busy", "The Link Hub is busy. Try again in a moment.") end
  local acc = self.store.accounts[self.store.names[sk] or ""]
  -- the same slow work whether or not the name exists
  local want = acc and acc.rec.hash or ""
  local got = self:verifyHash(code, acc and acc.rec.salt or DUMMY_SALT, acc and acc.rec.iters or Kdf.HUB_ITERS)
  if not (acc and Crypto.equal(got, want)) then
    self:failed(sk)
    return NOPE
  end
  self.fails[sk] = nil
  if msg.revokeOthers == true then acc.keys = {} end
  local key = self:newKey(acc, msg.label)
  self.stats.recovered = self.stats.recovered + 1
  self:save(true)
  if self.log then self.log:info("accounts: an account was recovered on a new device") end
  return { type = "acct_created", account = self:view(acc), key = key, gen = acc.rec.gen }
end

function AH:regen(msg)
  local acc = self:auth(msg)
  if not acc then return err("signin", "Sign in again.") end
  if not self:slowOk() then return err("busy", "The Link Hub is busy. Try again in a moment.") end
  local old = msg.old ~= nil and RecoveryCode.parse(msg.old) or nil
  if old and not Crypto.equal(self:verifyHash(old, acc.rec.salt, acc.rec.iters), acc.rec.hash) then old = nil end
  local from = acc.rec.gen
  local code = self:newRecovery(acc)
  acc.seals = acc.seals or {}
  -- with the old code: other devices open the new one at their next sign-in;
  -- without it (this device lost it): they are told it changed
  acc.seals[#acc.seals + 1] = { from = from, blob = old and Seal.close(old, RecoveryCode.parse(code), acc.id, self.random) or false }
  while #acc.seals > AH.MAX_SEALS do table.remove(acc.seals, 1) end
  self:save(true)
  return { type = "acct_code", recovery = code, gen = acc.rec.gen }
end

function AH:revoke(msg)
  local acc = self:auth(msg)
  if not acc then return err("signin", "Sign in again.") end
  local mine = hashKey(msg.key)
  for h in pairs(acc.keys) do if h ~= mine then acc.keys[h] = nil end end
  self:save(true)
  return { type = "acct_ok", account = self:view(acc), gen = acc.rec.gen }
end

function AH:rename(msg)
  local acc = self:auth(msg)
  if not acc then return err("signin", "Sign in again.") end
  local display, reason, words = Names.check(msg.name, self.cfg.blockedWords)
  if not display then return err(reason, words) end
  local sk = Names.skeleton(display)
  if sk == acc.skel then -- only the case / separators change
    acc.name = display
    self:save(true)
    return { type = "acct_ok", account = self:view(acc), gen = acc.rec.gen }
  end
  local days = tonumber(self.cfg.renameDays) or 7
  if acc.renamedAt and self.now() - acc.renamedAt < days * 86400 then
    return err("cooldown", ("You can change your name once every %d days."):format(days))
  end
  self:purgeHeld()
  if not self:free(sk, acc.id) then return err("taken", TAKEN) end
  -- the old name stays this account's for holdDays, then anyone may take it
  self.store.names[acc.skel] = nil
  self.store.held[acc.skel] = { id = acc.id, untilAt = self.now() + (tonumber(self.cfg.holdDays) or 30) * 86400 }
  self.store.held[sk] = nil
  self.store.names[sk] = acc.id
  acc.name, acc.skel, acc.renamedAt = display, sk, self.now()
  self:save(true)
  return { type = "acct_ok", account = self:view(acc), gen = acc.rec.gen }
end

function AH:linkDiscord(msg)
  local acc = self:auth(msg)
  if not acc then return err("signin", "Sign in again.") end
  local d = self.hub and self.hub.discord
  local u = d and d:userFor(msg.discord)
  if not u then return err("discord", "Sign in with Discord again.") end
  local other = self.store.discord[u.id]
  if other and other ~= acc.id then return err("linked", "That Discord account already has a name here.") end
  if acc.discord and acc.discord ~= u.id then self.store.discord[acc.discord] = nil end
  acc.discord = u.id
  self.store.discord[u.id] = acc.id
  self:save(true)
  return { type = "acct_ok", account = self:view(acc), gen = acc.rec.gen }
end

function AH:signout(msg)
  local acc = self:auth(msg)
  if acc then
    acc.keys[hashKey(msg.key)] = nil
    self:save(true)
  end
  return { type = "acct_ok" }
end

-- the name a Discord user linked (DiscordInvites / friends), or nil
function AH:nameForDiscord(discordId)
  local acc = self.store.accounts[self.store.discord[discordId or ""] or ""]
  return acc and acc.name or nil
end

-- a name -> its account (friends by username)
function AH:find(name)
  local acc = self.store.accounts[self.store.names[Names.skeleton(name)] or ""]
  return acc
end

function AH:message(conn, msg)
  local ty = msg.type
  if ty == "acct_info" then
    return { type = "acct_info", rules = { min = Names.MIN, max = Names.MAX }, discord = self.hub and self.hub.discord ~= nil or nil }
  elseif ty == "acct_check" then return self:check(msg)
  elseif ty == "acct_claim" then return self:claim(conn, msg)
  elseif ty == "acct_signin" then return self:signin(conn, msg)
  elseif ty == "acct_recover" then return self:recover(conn, msg)
  elseif ty == "acct_regen" then return self:regen(msg)
  elseif ty == "acct_revoke" then return self:revoke(msg)
  elseif ty == "acct_rename" then return self:rename(msg)
  elseif ty == "acct_link_discord" then return self:linkDiscord(msg)
  elseif ty == "acct_signout" then return self:signout(msg)
  end
  local so = require("src.online.hub.AccountSocial").message(self, conn, msg) if so then return so end -- priv1: view modes / MY GAME / groups / world tickets
  local fr = require("src.online.hub.AccountFriends").message(self, conn, msg) -- acct2: friends / invites / block / report
  if fr then return fr end
  return err("unknown", "Unknown account request.")
end

---------------------------------------------------------------- into the hub

function AH.install(Hub)
  if Hub._acct1 then return end
  Hub._acct1 = true
  local oStart, oMessage, oUpdate, oStop, oServices, oStatus =
    Hub.start, Hub.message, Hub.update, Hub.stop, Hub.services, Hub.status

  function Hub:start(...)
    local ok, why = oStart(self, ...)
    if not ok then return ok, why end
    local ac = self.cfg.accounts
    if ac and ac.enabled then
      self.accounts = AH.new({ cfg = ac, log = self.log, dataDir = self.cfg.dataDir, now = os.time, hub = self,
                               memory = self.opts and self.opts.memory })
    end
    return true
  end

  function Hub:message(conn, msg, line)
    local ty = msg and msg.type
    if type(ty) == "string" and ty:sub(1, 5) == "acct_" then
      local Conn = require("src.online.hub.Conn")
      local caps = self.cfg.caps
      if not Conn.allow(conn, self.now(), caps.messagesPerSecond, caps.messageBurst) then return end
      conn.lastSeen = self.now()
      if not self.accounts then return conn:send(err("off", "This Link Hub has no accounts.")) end
      local ok, reply = pcall(self.accounts.message, self.accounts, conn, msg)
      if not ok then
        self.log:error("accounts: %s", tostring(reply):gsub("%w%w%w%w%w%-%w%w%w%w%w[%w%-]*", "<hidden>"))
        reply = err("error", "The hub had a problem.")
      end
      if reply then conn:send(reply) end
      return
    end
    return oMessage(self, conn, msg, line)
  end

  function Hub:update(...)
    oUpdate(self, ...)
    if self.accounts then
      local ok, e = pcall(self.accounts.update, self.accounts)
      if not ok then self.log:error("accounts: %s", tostring(e)) end
    end
  end

  function Hub:stop(...)
    if self.accounts and self.accounts.dirty then pcall(self.accounts.save, self.accounts, true) end
    return oStop(self, ...)
  end

  function Hub:services()
    local s = oServices(self)
    if self.accounts then s[#s + 1] = "accounts" end
    return s
  end

  function Hub:status()
    local s = oStatus(self)
    if self.accounts then s.accounts = { count = self.accounts.count, stats = self.accounts.stats } end
    return s
  end
  pcall(function() require("src.online.hub.AccountSocial").install(Hub) end) -- priv1: the hub's worlds enforce view modes (after the accounts start)
end

return AH
