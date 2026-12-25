-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially.

-- acct1: THE GAME'S SIDE OF LINK HUB ACCOUNTS (docs/online-accounts.md).
-- Game-neutral: every game's online menu and the launcher use it.
--
--   Account.current() -> rec | nil (AccountStore; no network)
--   Account.check(name)            -> reply | nil, why   (is it free?)
--   Account.claim(name, opts)      -> rec, code | nil, why
--   Account.recover(name, code, revokeOthers) -> rec | nil, why
--   Account.signin()               -> rec, note | nil, why  (syncs a regenerated code)
--   Account.regen()                -> code | nil, why
--   Account.revokeOthers() / rename(name) / linkDiscord(session) / signout()
--   Account.job(fnName, ...)       -> a Util.job running one of the above
--
-- Every call is synchronous (run it in Account.job from a frame). The
-- address: the saved hub, else HubApi.defaultAddress (POKEPORT_DISCORD_HUB
-- for harnesses, else the official hub). Account.transport (tests): the
-- same shape as HubApi.transport.

local HubApi = require("src.online.discord.HubApi")
local Store = require("src.online.accounts.AccountStore")
local RecoveryCode = require("src.online.accounts.RecoveryCode")
local Names = require("src.online.accounts.Names")

local A = {}

A.transport = nil
A.address = nil -- set by tests / settings; nil: HubApi.defaultAddress

function A.current() return Store.load() end

local function hubFor(rec)
  return A.address or HubApi.defaultAddress(rec and rec.hub)
end

local function label()
  local os_ = love and love.system and love.system.getOS and love.system.getOS() or "PC"
  return tostring(os_):sub(1, 24)
end

local function ask(address, msg)
  if not address then return nil, "No Link Hub is set." end
  local reply, why
  if A.transport then reply, why = A.transport(address, msg)
  else reply, why = HubApi.request(address, msg, { timeout = 10 }) end
  if not reply then return nil, why or "The Link Hub did not answer." end
  if reply.type == "acct_error" then return nil, tostring(reply.text or reply.reason or "The Link Hub refused."), reply.reason end
  if reply.type == "hub_error" or reply.type == "join_error" then return nil, "This Link Hub is too old for accounts." end
  return reply
end

function A.check(name)
  local display, _, words = Names.check(name)
  if not display then return nil, words end
  return ask(hubFor(nil), { type = "acct_check", name = display })
end

function A.claim(name, opts)
  opts = opts or {}
  local display, _, words = Names.check(name)
  if not display then return nil, words end
  local address = hubFor(nil)
  local r, why = ask(address, { type = "acct_claim", name = display, label = label(), discord = opts.discord })
  if not r then return nil, why end
  local code = RecoveryCode.parse(r.recovery)
  local rec = { hub = opts.hub, id = r.account.id, name = r.account.name,
                key = r.key, code = code, gen = r.gen, discord = r.account.discord }
  if not Store.save(rec) then return nil, "Couldn't save the account on this device." end
  return Store.load() or rec, r.recovery
end

function A.recover(name, code, revokeOthers)
  local canon, words = RecoveryCode.parse(code)
  if not canon then return nil, words end
  if type(name) ~= "string" or #name < 1 then return nil, "Type your name." end
  local r, why = ask(hubFor(nil), { type = "acct_recover", name = name, code = canon,
                                    revokeOthers = revokeOthers == true, label = label() })
  if not r then return nil, why end
  local rec = { id = r.account.id, name = r.account.name, key = r.key, code = canon, gen = r.gen, discord = r.account.discord }
  if not Store.save(rec) then return nil, "Couldn't save the account on this device." end
  return Store.load() or rec
end

-- open the seals the hub sent (each = the next code locked with the one before)
function A.applySeals(rec, gen, seals)
  if not rec.code or (rec.gen or 0) >= gen then return rec, nil end
  local Seal = require("src.online.accounts.Seal")
  local code, at = rec.code, rec.gen or 0
  table.sort(seals or {}, function(a, b) return (a.from or 0) < (b.from or 0) end)
  for _, s in ipairs(seals or {}) do
    if s.from == at then
      local nextCode = s.blob and Seal.open(code, s.blob, rec.id) or nil
      if not nextCode then break end
      code, at = nextCode, at + 1
    end
  end
  if at == gen then
    rec.code, rec.gen, rec.codeStale = code, gen, nil
    return rec, "Your recovery code was changed on another device: LINK SETTINGS shows the new one."
  end
  rec.code, rec.codeStale = nil, true
  return rec, "Your recovery code was changed on another device. See it there, or make a new one here."
end

function A.signin()
  local rec = Store.load()
  if not rec then return nil, "Not signed in." end
  local r, why, reason = ask(hubFor(rec), { type = "acct_signin", account = rec.id, key = rec.key, gen = rec.gen })
  if not r then
    if reason == "signin" then Store.clear() end -- this device was signed out (revoked)
    return nil, why
  end
  rec.name, rec.discord = r.account.name, r.account.discord
  local note
  if (rec.gen or 0) < r.gen then rec, note = A.applySeals(rec, r.gen, r.seals) end
  Store.save(rec)
  return Store.load() or rec, note
end

function A.regen()
  local rec = Store.load()
  if not rec then return nil, "Not signed in." end
  local r, why = ask(hubFor(rec), { type = "acct_regen", account = rec.id, key = rec.key, old = rec.code })
  if not r then return nil, why end
  rec.code, rec.gen, rec.codeStale = RecoveryCode.parse(r.recovery), r.gen, nil
  Store.save(rec)
  return r.recovery
end

local function authed(ty, extra)
  local rec = Store.load()
  if not rec then return nil, "Not signed in." end
  local msg = { type = ty, account = rec.id, key = rec.key }
  for k, v in pairs(extra or {}) do msg[k] = v end
  local r, why = ask(hubFor(rec), msg)
  if not r then return nil, why end
  if r.account then
    rec.name, rec.discord = r.account.name, r.account.discord
    Store.save(rec)
  end
  return Store.load() or rec
end

function A.revokeOthers() return authed("acct_revoke") end
function A.rename(name)
  local display, _, words = Names.check(name)
  if not display then return nil, words end
  return authed("acct_rename", { name = display })
end
function A.linkDiscord(session) return authed("acct_link_discord", { discord = session }) end

function A.signout()
  local rec = Store.load()
  if rec then pcall(ask, hubFor(rec), { type = "acct_signout", account = rec.id, key = rec.key }) end
  Store.clear()
  return true
end

-- the recovery code for LINK SETTINGS (grouped), or nil
function A.code()
  local rec = Store.load()
  return rec and rec.code and RecoveryCode.group(rec.code) or nil
end

function A.job(fnName, ...)
  local args = { ... }
  local n = select("#", ...)
  local Util = require("src.online.net.Util")
  return Util.job(function()
    local r1, r2 = A[fnName](unpack(args, 1, n))
    if r1 == nil then return nil, r2 end
    return { r1, r2 }
  end)
end

return A
