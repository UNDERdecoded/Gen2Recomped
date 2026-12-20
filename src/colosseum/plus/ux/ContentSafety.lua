-- Copyright (c) 2026 Cedric. All rights reserved.
-- Source-available under the Gen2Recomped License (see LICENSE.md): you may
-- read, build and privately modify this file; you may not redistribute it or
-- use it commercially. Disc-derived data is excluded and is not the
-- copyright holder's to license.

-- COLOSSEUM+ PLUS UX round 1: CONTENT ERRORS NEVER BLOCK PLAY (user report 2026-12-18: "we have 4 errors at the bottom
-- of the screen when launching colosseum +").
--
-- Those were the session's start toast "COLOSSEUM+ data: 4 error(s): room plus:cinder_core npc lq04_hale: script
-- lq04k.talk_hale is not defined" (PlusBoot.newSession): another agent's LQ04 files caught mid-edit. Content errors are a
-- DEVELOPER's matter, so:
--   * report(session, c): every load error / warning goes to the log ([warn] colosseum+ content: ...); the toast at the
--     bottom of the screen only in the DEVELOPER VIEW (the room editor's mark file colosseum_plus/dev/editor.txt, or
--     COLOPLUS_EDITOR=1 / COLOPLUS_DEV=1);
--   * install(session): talking to a + person whose talk script is missing (or whose trainer row is missing) logs a
--     warning and plays a SAFE FALLBACK LINE (plus.npc_fallback) in the speaker's name plate instead of doing nothing;
--     a script that fails mid-run, a missing encounter table, a door to a missing room: logged; their toasts only in
--     the developer view (M.DEV_ONLY patterns). The developer view keeps every toast as before.

local M = {}
M.FALLBACK = "plus.npc_fallback"
-- toasts that are content / script errors (shown in the developer view only; always logged)
M.DEV_ONLY = { "^COLOSSEUM%+ data", "^script ", "^no %+ trainer", "^no %+ encounter", "is not in the cache$", "^wild battle: ",
  "^COLOSSEUM%+ start: " }
M.stats = { reported = 0, hidden = 0, fallbacks = 0, logged = 0 }

local function log(level, fmt, ...)
  M.stats.logged = M.stats.logged + 1
  local args = { ... }
  pcall(function() local L = require("src.core.Logger"); (L[level] or L.info)(fmt, unpack(args)) end)
end

function M.devView()
  if os.getenv and (os.getenv("COLOPLUS_DEV") == "1" or os.getenv("COLOPLUS_EDITOR") == "1") then return true end
  local ok, on = pcall(function() return require("src.colosseum.plus.PlusMode").editorEnabled() end)
  return ok and on == true
end

function M.isDevOnly(text)
  text = tostring(text)
  for _, p in ipairs(M.DEV_ONLY) do if text:find(p) then return true end end
  return false
end

-- the start report (replaces the error toast in PlusBoot.newSession)
function M.report(session, c)
  local errs = c and c.errors or {}
  for _, e in ipairs(errs) do log("warn", "colosseum+ content: %s", tostring(e)) end
  for _, w in ipairs(c and c.warnings or {}) do log("info", "colosseum+ content (warning): %s", tostring(w)) end
  M.stats.reported = M.stats.reported + #errs
  if #errs > 0 and M.devView() and session and session.toast then
    session:toast(("COLOSSEUM+ data: %d error(s): %s"):format(#errs, errs[1]), 8)
  end
  return #errs
end

-- the fallback talk: one safe line in the person's name plate
function M.fallbackFn(p) p.say(M.FALLBACK) end

local function scriptExists(content, ref)
  local ns, name = tostring(ref):match("^([^%.]+)%.(.+)$")
  local q = ns and content and content.quests and content.quests[ns]
  return q and type(q.scripts) == "table" and type(q.scripts[name]) == "function" or false
end
M.scriptExists = scriptExists

function M.install(session)
  if not session or session._plusux1Safety then return false end
  session._plusux1Safety = true
  -- 1. toasts: content / script errors only in the developer view (always logged)
  local toast = session.toast
  session.toast = function(self, text, secs)
    if M.isDevOnly(text) and not M.devView() then
      M.stats.hidden = M.stats.hidden + 1
      log("warn", "colosseum+ (hidden in play): %s", tostring(text))
      return
    end
    return toast(self, text, secs)
  end
  -- 2. a talk whose script is missing: a warning + the fallback line
  local runner = session.runner
  if runner and not runner._plusux1 then
    runner._plusux1 = true
    local start = runner.start
    runner.start = function(self, ref, opts)
      if opts and opts.npc and opts.interactive ~= false and not opts.fn and not scriptExists(self.content, ref) then
        M.stats.fallbacks = M.stats.fallbacks + 1
        log("warn", "colosseum+ content: %s talks with script %s, which is not defined - fallback line", tostring(opts.npc), tostring(ref))
        local o = {}
        for k, v in pairs(opts) do o[k] = v end
        o.fn = M.fallbackFn
        return start(self, ref, o)
      end
      return start(self, ref, opts)
    end
  end
  -- 3. a + trainer row that is missing (no talk script either): the same fallback
  local pf = session.field
  if pf and not pf._plusux1 then
    pf._plusux1 = true
    local startNpc = pf.startNpc
    pf.startNpc = function(self, e, why)
      local c = self.s and self.s.watcher and self.s.watcher.content
      if e and not e.talk and e.trainer and c and not (c.trainers or {})[e.trainer] then
        M.stats.fallbacks = M.stats.fallbacks + 1
        log("warn", "colosseum+ content: %s's trainer %s is not defined - fallback line", tostring(e.id), tostring(e.trainer))
        if why == "sight" then return nil end
        return self.s.runner:start(tostring(e.trainer), { interactive = true, npc = e.id, speaker = self:speakerOf(e), fn = M.fallbackFn })
      end
      return startNpc(self, e, why)
    end
  end
  return true
end

return M
