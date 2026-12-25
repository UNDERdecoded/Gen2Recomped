-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- priv2: WHO MAY JOIN A PLAYER-HOSTED WORLD (docs/online-accounts.md
-- "Privacy, groups and channels"). OnlineWorld.hostWorld attaches it (one
-- line); WorldHost asks it at w_hello (one line) and for each connection's
-- first w_info (the priv1 line, `self.vis or self.gate`).
--
-- The host's MY GAME setting (Social: PRIVATE / FRIENDS CAN JOIN / PUBLIC)
-- decides, against the joiner's HUB-VERIFIED identity - never a name the
-- joiner claims:
--   * each connection gets its own challenge (w_info.chal) and the host's
--     Link Hub name (w_info.gate); the joiner answers w_hello { tk = its world
--     ticket's handle, tkp = HMAC(secret, "priv2-host:<host>:<chal>") }. The
--     secret never leaves the joiner, and the proof is bound to this host, so
--     the host can't replay it at the hub's worlds or at someone else's world.
--   * the host hands handle + challenge + proof to the hub over its own signed
--     account connection (acct_world_verify); the hub checks the proof against
--     the ASKING account's name and answers the joiner's name and friend /
--     group / invited / blocked - never an account id.
--   PUBLIC   anyone (a verified joiner either side blocks is turned away)
--   FRIENDS  verified mutual friends, group mates, friends invited through
--            the hub (FRIENDS > INVITE), or anyone with the GUEST CODE
--   PRIVATE  friends invited through the hub, or the GUEST CODE
-- A joiner without a Link Hub name gets in only to a PUBLIC world or with the
-- guest code (w_hello.pass; the host's world menu shows it). A host without
-- a Link Hub name keeps the old behaviour (the world's join code is the key).
-- Refusals all read the same ("This game is private.") so a block can't be
-- told apart from any other no. Nothing here is logged except the outcome.

local G = {}
G.__index = G
G.VERIFY_TIMEOUT = 12
G.MAX_PENDING = 8
G.CODE_LEN = 6
G.CODE_ABC = "23456789ABCDEFGHJKMNPQRSTUVWXYZ" -- priv3: the world codes' 31 symbols (no 0 O 1 I L), so the code keyboards can type it

G.TEXT = {
  private = "This game is private. Ask the host to invite you, or for its guest code.",
  friends = "Only the host's friends can join this game (or ask the host for its guest code).",
  nocheck = "Couldn't check your Link Hub name with the hub. Try again in a moment.",
  busy = "The host is busy letting others in. Try again in a moment.",
}

local function randomCode()
  local ok, Crypto = pcall(require, "src.online.discord.Crypto")
  local bytes = ok and Crypto.randomBytes(G.CODE_LEN) or nil
  local out = {}
  for i = 1, G.CODE_LEN do
    local b = bytes and bytes:byte(i) or math.random(0, 255)
    local k = (b % #G.CODE_ABC) + 1
    out[i] = G.CODE_ABC:sub(k, k)
  end
  return table.concat(out)
end
G.randomCode = randomCode

-- opts (all optional; tests pass their own):
--   hostName() -> the host's Link Hub name | nil (not signed in)
--   access()   -> "private" | "friends" | "public"
--   verify(tk, chal, tkp) -> a job (update() -> state; .result) or the answer table
--   code       the guest code (default: a fresh random one per world)
function G.attach(host, opts)
  local self = setmetatable({ host = host, opts = type(opts) == "table" and opts or {}, pending = {} }, G)
  self.code = type(self.opts.code) == "string" and self.opts.code:upper() or randomCode()
  host.gate = self
  return self
end

function G:hostName()
  if self.opts.hostName then return self.opts.hostName() end
  local ok, rec = pcall(function() return require("src.online.accounts.AccountStore").load() end)
  return ok and type(rec) == "table" and type(rec.name) == "string" and rec.name or nil
end

function G:access()
  local a
  if self.opts.access then a = self.opts.access()
  else
    local ok, st = pcall(function() return require("src.online.accounts.Social").state() end)
    a = ok and st and st.access or nil
  end
  if a == "private" or a == "public" then return a end
  return "friends"
end

function G:guestCode() return self.code end
function G:newGuestCode() self.code = randomCode() return self.code end

-- priv3: what the host's GUEST CODE row shows (WorldMenu, ColoScreens):
-- the code, or why none is needed. gate = host.gate or nil
function G.label(gate)
  if not gate then return "NOT NEEDED", false end
  if not gate:hostName() then return "OFF (NO HUB NAME)", false end
  if gate:access() == "public" then return "OFF (PUBLIC)", false end
  return gate:guestCode(), true
end

-- priv3: "<world code>+<guest code>" (a typed code) -> world code, guest code | nil
function G.splitCode(text)
  if type(text) ~= "string" then return text, nil end
  local code, p = text:match("^(.-)%s*%+%s*(%w+)%s*$")
  if code and code ~= "" and #p <= 16 then return code, p:upper() end
  return text, nil
end

-- the first w_info to a connection: its challenge and the host's name
function G:infoFor(m)
  local info = self.host:infoMessage()
  local name = self:hostName()
  info.world.access = name and self:access() or nil
  if name then
    local okC, Crypto = pcall(require, "src.online.discord.Crypto")
    m.chal = okC and Crypto.token(12) or (tostring(math.random(1e9)) .. tostring(math.random(1e9)))
    info.chal, info.gate = m.chal, name
  end
  return info
end

local function verifyJob(self, tk, chal, tkp)
  if self.opts.verify then return self.opts.verify(tk, chal, tkp) end
  return require("src.online.net.Util").job(function()
    return require("src.online.accounts.Friends")._ask("acct_world_verify", { tk = tk, chal = chal, tkp = tkp })
  end)
end

local function passOk(self, msg)
  if type(msg.pass) ~= "string" or #msg.pass > 16 then return false end
  local ok, Crypto = pcall(require, "src.online.discord.Crypto")
  local given = msg.pass:gsub("%s+", ""):upper()
  if ok then return Crypto.equal(given, self.code) end
  return given == self.code
end

-- WorldHost.onHello, after its own admission checks: decide now or after the hub answers
function G:hello(member, msg)
  member.gateWho = nil
  local name = self:hostName()
  if not name then return self:admit(member, msg, nil) end
  local pass = passOk(self, msg)
  local chal = member.chal
  member.chal = nil
  if chal and type(msg.tk) == "string" and type(msg.tkp) == "string" then
    local n = 0
    for _ in pairs(self.pending) do n = n + 1 end
    if n >= G.MAX_PENDING then return self.host:refuse(member, "busy", G.TEXT.busy) end
    local okJ, job = pcall(verifyJob, self, msg.tk:sub(1, 64), chal, msg.tkp:sub(1, 64))
    if okJ and type(job) == "table" and job.update then
      self.pending[member] = { job = job, msg = msg, pass = pass, at = self.host:now() }
      return self:update()
    end
    return self:decide(member, msg, okJ and type(job) == "table" and job or nil, pass, not okJ)
  end
  return self:decide(member, msg, nil, pass, false)
end

function G:decide(member, msg, who, pass, failed)
  if who and who.ok ~= true then who = nil end
  local access = self:access()
  if who and who.blocked then return self.host:refuse(member, "private", G.TEXT.private) end
  if access == "public" or pass then return self:admit(member, msg, who) end
  if who and (who.invited or (access == "friends" and (who.friend or who.group))) then
    return self:admit(member, msg, who)
  end
  if failed then return self.host:refuse(member, "private", G.TEXT.nocheck) end
  return self.host:refuse(member, "private", access == "friends" and G.TEXT.friends or G.TEXT.private)
end

function G:admit(member, msg, who)
  member.gateOk = true
  member.gateWho = who and { name = who.name } or nil
  return self.host:onHello(member, msg)
end

-- WorldHost.onHello's second pass: the verified name + mark
function G:apply(member)
  local who = member.gateWho
  member.gateWho = nil
  member.verified = nil
  if who and type(who.name) == "string" then
    local P = require("src.online.world.WorldProtocol")
    local name = P.cleanName(who.name)
    if name then member.name, member.verified = name, true end
  end
end

local function stillWaiting(self, member)
  if member.state ~= "pending" then return false end
  local key = member.peerId
  return key == nil or self.host.byPeer[key] == member
end

-- WorldHost.update: answers from the hub
function G:update()
  local now = self.host:now()
  for member, p in pairs(self.pending) do
    if not stillWaiting(self, member) then
      self.pending[member] = nil
    else
      local st = p.job:update()
      if st == "done" or (st ~= "running" and p.job.result ~= nil) then
        self.pending[member] = nil
        local r = p.job.result
        self:decide(member, p.msg, type(r) == "table" and r or nil, p.pass, type(r) ~= "table")
      elseif st ~= "running" or now - p.at > G.VERIFY_TIMEOUT then
        self.pending[member] = nil
        self:decide(member, p.msg, nil, p.pass, true)
      end
    end
  end
end

return G
