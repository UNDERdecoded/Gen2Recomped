-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- PKCE (RFC 7636) and the one-time sign-in state, for SIGN IN WITH DISCORD.
--
-- THE FLOW (docs/discord-setup.md):
--   1. the game makes { verifier, challenge = S256(verifier), state } here
--   2. it tells its hub "discord_begin" { state, challenge }; the hub keeps
--      the pair and answers with Discord's authorize URL (redirect_uri = the
--      hub's own https://<hub>/auth/discord/callback)
--   3. the system browser shows Discord's consent page; Discord sends the
--      browser back to the hub with ?code&state; the hub keeps the code under
--      the state (it cannot use it yet: it has no verifier)
--   4. the game polls "discord_poll" { state, verifier }: the hub checks
--      S256(verifier) == challenge, then exchanges code + verifier + the
--      CLIENT SECRET (only the hub has it: an environment variable on the
--      server) with Discord, links the Discord account and hands the game a
--      session token.
-- Someone who sees the redirect (the code and the state) still can't sign
-- in: only the game that started the flow holds the verifier.

local Crypto = require("src.online.discord.Crypto")

local Pkce = {}

Pkce.VERIFIER_BYTES = 48     -- 64 base64url characters (RFC: 43..128)
Pkce.STATE_BYTES = 18        -- 24 characters

function Pkce.challenge(verifier)
  return Crypto.b64url(Crypto.sha256(verifier))
end

function Pkce.new()
  local verifier = Crypto.token(Pkce.VERIFIER_BYTES)
  return { verifier = verifier, challenge = Pkce.challenge(verifier),
           state = Crypto.token(Pkce.STATE_BYTES), method = "S256" }
end

-- RFC 7636 4.1: 43..128 of [A-Z a-z 0-9 - . _ ~]
function Pkce.validVerifier(v)
  return type(v) == "string" and #v >= 43 and #v <= 128 and not v:find("[^%w%-%._~]")
end

-- a challenge is a base64url SHA-256: 43 characters
function Pkce.validChallenge(c)
  return type(c) == "string" and #c == 43 and not c:find("[^%w%-_]")
end

-- our states are base64url, 16..64 characters
function Pkce.validState(s)
  return type(s) == "string" and #s >= 16 and #s <= 64 and not s:find("[^%w%-_]")
end

function Pkce.verify(verifier, challenge)
  if not (Pkce.validVerifier(verifier) and Pkce.validChallenge(challenge)) then return false end
  return Crypto.equal(Pkce.challenge(verifier), challenge)
end

return Pkce
