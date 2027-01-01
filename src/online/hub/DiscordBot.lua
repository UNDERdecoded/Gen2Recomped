-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- THE OPTIONAL DISCORD BOT of a Link Hub: two slash commands answered over
-- Discord's HTTP interactions endpoint (https://<hub>/discord/interactions):
--
--   /invite [game]   the hub's world code(s) as links (web page + recomped://)
--   /join code       turns any code a player pastes -- a PRIVATE lobby's
--                    direct code, a hub code, a short code, a world code --
--                    into links friends tap (no hub needed to use them)
--
-- Every request is checked against the app's Ed25519 PUBLIC key (config
-- discord.publicKey) before anything else, as Discord requires; the check
-- runs `openssl pkeyutl -verify -rawin` (OpenSSL 3, standard on the server).
-- The BOT TOKEN is only needed once, to register the commands:
--   POKEPORT_DISCORD_BOT_TOKEN=... love tools/online-hub --discord-register-commands
--
-- DiscordBot.verifier may be replaced (tests): fn(pubHex, sigHex, message) -> bool.

local Json = require("src.link.Json")
local InviteLink = require("src.online.discord.InviteLink")

local Bot = {}

Bot.MAX_SKEW = 300

-- the commands, as Discord's API takes them
Bot.COMMANDS = {
  { name = "invite", description = "Links to this Link Hub's worlds", type = 1,
    options = { { type = 3, name = "game", description = "A game id, e.g. platinum", required = false } } },
  { name = "join", description = "Turn a RetroRecomped code into links your friends can tap", type = 1,
    options = { { type = 3, name = "code", description = "The code (a private lobby's code works)", required = true } } },
}

local function writeFile(path, bytes)
  local f = io.open(path, "wb")
  if not f then return false end
  f:write(bytes)
  f:close()
  return true
end

-- the raw 32-byte key as a SubjectPublicKeyInfo PEM
function Bot.pem(pubHex)
  local Crypto = require("src.online.discord.Crypto")
  local raw = Crypto.unhex(pubHex)
  if not raw or #raw ~= 32 then return nil end
  local der = Crypto.unhex("302a300506032b6570032100") .. raw
  return "-----BEGIN PUBLIC KEY-----\n" .. Crypto.b64(der) .. "\n-----END PUBLIC KEY-----\n"
end

function Bot.opensslVerify(pubHex, sigHex, message, dir)
  local Crypto = require("src.online.discord.Crypto")
  local sig = Crypto.unhex(sigHex or "")
  local pem = Bot.pem(pubHex or "")
  if not (sig and #sig == 64 and pem) then return false end
  dir = dir or "."
  local base = ("%s/ed_%d_%d"):format(dir, os.time(), math.random(1, 1e9))
  local ok = writeFile(base .. ".pem", pem) and writeFile(base .. ".sig", sig) and writeFile(base .. ".msg", message)
  local verified = false
  if ok then
    local p = io.popen(('openssl pkeyutl -verify -pubin -inkey "%s" -rawin -in "%s" -sigfile "%s" 2>&1')
      :format(base .. ".pem", base .. ".msg", base .. ".sig"))
    local out = p and p:read("*a") or ""
    if p then p:close() end
    verified = out:find("Signature Verified Successfully", 1, true) ~= nil
  end
  os.remove(base .. ".pem") os.remove(base .. ".sig") os.remove(base .. ".msg")
  return verified
end

Bot.verifier = nil

local function reply(content, ephemeral)
  return Json.encode({ type = 4, data = { content = content, flags = ephemeral and 64 or 0,
                                          allowed_mentions = { parse = {} } } })
end

local function option(data, name)
  for _, o in ipairs(type(data) == "table" and data.options or {}) do
    if o.name == name then return o.value end
  end
  return nil
end

-- a pasted code -> { kind, code } (any wrapper: links, secrets, plain codes)
function Bot.classify(text)
  if type(text) ~= "string" then return nil end
  local inv = InviteLink.parse(text)
  if inv then return inv end
  local InviteCode = require("src.online.InviteCode")
  local dec, raw = InviteCode.findInText(text, nil)
  if not dec then return nil end
  local kind = "battle"
  if dec.type ~= "short" then
    if dec.kind == "world" then kind = "world"
    elseif dec.kind == "hub" and tonumber(dec.ticket or dec.nonce) == 0 then kind = "hub" end
  end
  if dec.type == "short" then return InviteLink.check({ kind = kind, code = dec.room or raw }) end
  return InviteLink.check({ kind = kind, code = InviteCode.group(raw or "") })
end

local function links(dh, inv)
  local out = {}
  local web = dh.publicUrl ~= "" and InviteLink.webLink(dh.publicUrl, inv) or nil
  if web then out[#out + 1] = web end
  out[#out + 1] = "`" .. InviteLink.deepLink(inv) .. "`"
  out[#out + 1] = "Code: `" .. inv.code .. "`"
  return table.concat(out, "\n")
end

function Bot.command(dh, body)
  local data = body.data or {}
  dh.stats.commands = dh.stats.commands + 1
  if data.name == "invite" then
    local want = option(data, "game")
    local worlds = dh.hub and dh.hub.worldList and dh.hub:worldList() or nil
    local lines = {}
    for _, w in ipairs(worlds or {}) do
      if not want or tostring(w.game) == tostring(want):lower() then
        lines[#lines + 1] = ("**%s** (%s)\n%s"):format(tostring(w.name or "World"), tostring(w.game or "?"),
                                                     links(dh, { kind = "world", code = w.code, game = w.game }))
      end
    end
    if #lines == 0 then
      return reply("No world for that here. Host a private lobby in the game (LINK > HOST, or the launcher's HOST WITH FRIENDS) and use /join with its code.", true)
    end
    return reply("Join a world:\n" .. table.concat(lines, "\n\n"), false)
  elseif data.name == "join" then
    local inv = Bot.classify(option(data, "code"))
    if not inv then return reply("That doesn't look like a RetroRecomped code.", true) end
    return reply(("Join %s:\n%s"):format(inv.kind, links(dh, inv)), false)
  end
  return reply("Unknown command.", true)
end

-- (status, body) for one interactions request
function Bot.handle(dh, req)
  local sig = req.headers["x-signature-ed25519"]
  local ts = req.headers["x-signature-timestamp"]
  if not (sig and ts and tonumber(ts)) or math.abs(os.time() - tonumber(ts)) > Bot.MAX_SKEW then
    return 401, "{}"
  end
  local verify = Bot.verifier or function(p, s, m) return Bot.opensslVerify(p, s, m, dh:tmpDir()) end
  if not verify(dh.cfg.publicKey, sig, ts .. (req.body or "")) then return 401, "{}" end
  local ok, body = pcall(Json.decode, req.body or "")
  if not ok or type(body) ~= "table" then return 400, "{}" end
  if body.type == 1 then return 200, Json.encode({ type = 1 }) end
  if body.type == 2 then return 200, Bot.command(dh, body) end
  return 400, "{}"
end

-- PUT the commands (the hub's --discord-register-commands); blocking
function Bot.register(appId, botToken, dir)
  local HttpsOut = require("src.online.hub.HttpsOut")
  local job = HttpsOut.start({ method = "PUT", url = ("https://discord.com/api/v10/applications/%s/commands"):format(appId),
                               headers = { Authorization = "Bot " .. botToken, ["Content-Type"] = "application/json" },
                               body = Json.encode(Bot.COMMANDS), dir = dir })
  local deadline = os.time() + 40
  while os.time() < deadline do
    local res, why = job:poll()
    if res then return res.status >= 200 and res.status < 300, res.status, res.body end
    if res == false then return false, why end
    local okS, socket = pcall(require, "socket")
    if okS and socket.sleep then socket.sleep(0.1) end
  end
  return false, "timed out"
end

return Bot
